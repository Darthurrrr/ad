import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'effects.dart';
import 'games.dart';
import 'model.dart';

/// A route of actual playable games, four nodes per area; later areas replay them.
class JourneyScreen extends StatefulWidget {
  const JourneyScreen({super.key,required this.state,required this.play});
  final ValleyState state;
  final void Function(String) play;
  @override State<JourneyScreen> createState()=>_JourneyScreenState();
}
class _JourneyScreenState extends State<JourneyScreen> with SingleTickerProviderStateMixin {
  late final PageController pages;
  late final AnimationController breakFx;
  int page=0;
  int? breaking;
  double dragDistance=0;
  int get lastOpenPage=>widget.state.journeyCompleted~/4;
  @override void initState(){super.initState();page=lastOpenPage;pages=PageController(initialPage:page);breakFx=AnimationController(vsync:this,duration:const Duration(milliseconds:850));}
  @override void dispose(){pages.dispose();breakFx.dispose();super.dispose();}
  Future<void> changePage(int value) async {
    if(value<0||value>lastOpenPage||!pages.hasClients) return;
    await pages.animateToPage(value,duration:const Duration(milliseconds:650),curve:Curves.easeInOutCubic);
  }
  Future<void> openLevel(int index) async {
    if(index!=widget.state.journeyCompleted) return;
    final game=games.firstWhere((g)=>g.id==journeyGames[index%journeyGames.length]);
    final before=widget.state.journeyCompleted;
    await Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>GameScreen(state:widget.state,game:game,play:widget.play,journeyIndex:index)));
    if(!mounted || widget.state.journeyCompleted<=before) return;
    setState(()=>breaking=index);widget.play('reward');
    await breakFx.forward(from:0);
    if(!mounted) return;
    setState(()=>breaking=null);
    if(widget.state.journeyCompleted%4==0) await changePage(widget.state.journeyCompleted~/4);
  }
  void claimChest(){
    if(!widget.state.claimJourneyChest()) return;
    widget.play('reward');
    final name={'streakFreeze':'заморозка серии','xp15':'ускоритель опыта ×1,5','xp2':'ускоритель опыта ×2','xp3':'ускоритель опыта ×3'}[widget.state.inventory['lastChestReward']] ?? 'предмет';
    showDialog<void>(context:context,builder:(_)=>ValleyDialog(title:'Сундук путешественника',child:Column(mainAxisSize:MainAxisSize.min,children:[const Text('🥚',style:TextStyle(fontSize:48)),Text('Серебряное яйцо и $name добавлены в запас!',textAlign:TextAlign.center)])));
  }
  void claimMilestone(int milestone){
    if(!widget.state.claimJourneyMilestone(milestone))return;
    widget.play('reward');
    showDialog<void>(context:context,builder:(_)=>ValleyDialog(title:'Сундук · уровень $milestone',child:const Column(mainAxisSize:MainAxisSize.min,children:[Text('✦  НАГРАДА ПУТЕШЕСТВЕННИКА  ✦',style:TextStyle(color:ValleyColors.gold,fontWeight:FontWeight.bold)),SizedBox(height:10),Text('Серебряное яйцо · 150 монет · камень эволюции',textAlign:TextAlign.center,style:TextStyle(fontSize:17,fontWeight:FontWeight.bold))])));
  }
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:widget.state,builder:(context,_)=>Scaffold(body:Stack(fit:StackFit.expand,children:[
    Image.asset('assets/backgrounds/path_islands.jpg',fit:BoxFit.cover),
    Container(decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[const Color(0x66200e42),Colors.transparent,const Color(0x55200e42)]))),
    if(widget.state.particles) const SparkleField(count:12),
    SafeArea(child:LayoutBuilder(builder:(context,box)=>Stack(children:[
      Positioned.fill(child:GestureDetector(onHorizontalDragStart:(_)=>dragDistance=0,onHorizontalDragUpdate:(d)=>dragDistance+=d.delta.dx,onHorizontalDragEnd:(d){if(dragDistance< -45 || (d.primaryVelocity??0)<-150)changePage(page+1);if(dragDistance>45 || (d.primaryVelocity??0)>150)changePage(page-1);},child:PageView.builder(controller:pages,physics:const NeverScrollableScrollPhysics(),itemCount:lastOpenPage+1,onPageChanged:(n)=>setState(()=>page=n),itemBuilder:(context,area)=>_area(area,box.biggest)))),
      Positioned(left:8,top:4,child:FilledButton.tonal(onPressed:()=>Navigator.pop(context),child:const Text('‹  Долина'))),
      Positioned(right:10,top:7,child:Container(padding:const EdgeInsets.symmetric(horizontal:12,vertical:8),decoration:BoxDecoration(color:const Color(0xcc241a3e),borderRadius:BorderRadius.circular(18),border:Border.all(color:ValleyColors.border)),child:Text('✦ ${widget.state.gems}   ·   узлов: ${widget.state.journeyCompleted}',style:const TextStyle(fontWeight:FontWeight.bold,color:ValleyColors.text)))),
      if(page>0) Positioned(left:8,top:box.maxHeight*.45,child:_arrow(Icons.chevron_left,()=>changePage(page-1))),
      if(page<lastOpenPage) Positioned(right:8,top:box.maxHeight*.45,child:_arrow(Icons.chevron_right,()=>changePage(page+1))),
    ]))),
  ])));
  Widget _arrow(IconData icon,VoidCallback onTap)=>Material(color:const Color(0xbb241a3e),shape:const CircleBorder(),child:IconButton(onPressed:onTap,icon:Icon(icon,color:Colors.white),tooltip:'Перейти к островам'));
  Widget _area(int area,Size size){
    final positions=area.isEven?const [Offset(.16,.68),Offset(.38,.46),Offset(.62,.63),Offset(.84,.39)]:const [Offset(.16,.59),Offset(.38,.37),Offset(.62,.61),Offset(.84,.44)];
    final nodeSize=math.min(76.0,math.max(54.0,size.height*.20));
    return Stack(children:[
      Positioned.fill(child:CustomPaint(painter:_RoutePainter(positions))),
      for(var i=0;i<4;i++) Positioned(left:(size.width*positions[i].dx-nodeSize/2).clamp(0.0,size.width-nodeSize).toDouble(),top:(size.height*positions[i].dy-nodeSize/2).clamp(0.0,size.height-nodeSize).toDouble(),width:nodeSize,height:nodeSize,child:_node(area*4+i)),
      for(var i=0;i<4;i++) if(widget.state.canClaimJourneyMilestone(area*4+i+1)) Positioned(
        left:(size.width*positions[i].dx+nodeSize*.28).clamp(0.0,size.width-48).toDouble(),
        top:(size.height*positions[i].dy-nodeSize*.9).clamp(0.0,size.height-48).toDouble(),
        child:Material(color:const Color(0xee56336e),shape:const CircleBorder(),child:IconButton(key:ValueKey('journey-chest-${area*4+i+1}'),tooltip:'Награда за уровень ${area*4+i+1}',onPressed:()=>claimMilestone(area*4+i+1),icon:const Text('🎁',style:TextStyle(fontSize:23))))),
      if(area==1 && widget.state.journeyCompleted>=5) Positioned(left:size.width*.49-28,top:size.height*.24,child:Tooltip(message:widget.state.journeyChestClaimed?'Сундук открыт':'Получить награду',child:Material(color:const Color(0xcc382253),shape:const CircleBorder(),child:IconButton(key:const ValueKey('journey-chest'),onPressed:widget.state.journeyChestClaimed?null:claimChest,icon:Text(widget.state.journeyChestClaimed?'✓':'🎁',style:const TextStyle(fontSize:25)),tooltip:widget.state.journeyChestClaimed?'Сундук открыт':'Открыть сундук')))),
    ]);
  }
  Widget _node(int index){
    final done=index<widget.state.journeyCompleted, active=index==widget.state.journeyCompleted;
    return Semantics(button:true,enabled:active,label:'Уровень ${index+1}: ${done?'пройден':active?'доступен':'закрыт'}',child:InkWell(key:ValueKey('journey-node-$index'),onTap:active?()=>openLevel(index):null,customBorder:const CircleBorder(),child:Stack(alignment:Alignment.center,children:[
      if(breaking==index && widget.state.particles) SparkleBurst(animation:breakFx,color:const Color(0xffffe7a1)),
      AnimatedBuilder(animation:breakFx,builder:(context,child){final t=breaking==index?breakFx.value:0.0;return Transform.scale(scale:1-t*.35,child:Opacity(opacity:(1-t).clamp(0.0,1.0).toDouble(),child:child));},child:Container(decoration:BoxDecoration(shape:BoxShape.circle,color:const Color(0xaa271745),border:Border.all(color:active?ValleyColors.gold:done?const Color(0xffbde7e8):const Color(0xffa698bf),width:active?3:1.5),boxShadow:active?const [BoxShadow(color:Color(0xaaffd96b),blurRadius:20)]:[]),child:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[Text(done?'✧':'◆',style:TextStyle(fontSize:27,height:1,color:active?ValleyColors.gold:done?const Color(0xffbde7e8):const Color(0xffa89cb6))),Text('${index+1} · 1♦',style:const TextStyle(fontSize:10,color:Colors.white,fontWeight:FontWeight.bold))])))),
    ])));
  }
}
class _RoutePainter extends CustomPainter {
  const _RoutePainter(this.positions);
  final List<Offset> positions;
  @override void paint(Canvas canvas,Size size){
    final points=positions.map((p)=>Offset(p.dx*size.width,p.dy*size.height)).toList();
    final path=Path()..moveTo(points.first.dx,points.first.dy);
    for(var i=1;i<points.length;i++){final a=points[i-1],b=points[i];path.cubicTo(a.dx+(b.dx-a.dx)*.45,a.dy,b.dx-(b.dx-a.dx)*.45,b.dy,b.dx,b.dy);}
    canvas.drawPath(path,Paint()..color=const Color(0x997443c1)..style=PaintingStyle.stroke..strokeWidth=9..maskFilter=const MaskFilter.blur(BlurStyle.normal,5));
    canvas.drawPath(path,Paint()..color=const Color(0xffffe5a4)..style=PaintingStyle.stroke..strokeWidth=3..strokeCap=StrokeCap.round);
  }
  @override bool shouldRepaint(covariant _RoutePainter oldDelegate)=>oldDelegate.positions!=positions;
}
