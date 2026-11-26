enum V{ok,netTimeout,netError,notAudio,badStatus}
V classify(int s,String ct){final so=s==200||s==206;final c=ct.toLowerCase();final a=c.contains('audio/')||c.contains('video/')||c.contains('application/octet-stream');if(!so)return V.badStatus;if(!a)return V.notAudio;return V.ok;}
enum F{none,net,auth,gone,srv,rate,right}
F fclass(String? msg){if(msg==null)return F.srv;final m=msg.toLowerCase();if(m.contains('503')||m.contains('502')||m.contains('500'))return F.srv;if(m.contains('401')||m.contains('403')||m.contains('无权')||m.contains('vip'))return F.right;if(m.contains('404')||m.contains('下架')||m.contains('gone'))return F.gone;if(m.contains('429')||m.contains('rate'))return F.rate;if(m.contains('timeout')||m.contains('超时')||m.contains('socket'))return F.net;return F.srv;}
void main(){
  final List<List<dynamic>> p=[[200,'audio/mpeg'],[206,'video/mp4'],[200,'application/octet-stream'],[200,'text/html'],[404,'audio/mpeg'],[500,'AUDIO/MPEG'],[200,'Audio/Flac']];
  for(final x in p)print('P|${x[0]}|${x[1]}|${classify(x[0] as int,x[1] as String).name}');
  final f=['503','403 VIP','404 下架','429 rate limit','timeout','超时','socket error','普通错误',null];
  for(final x in f)print('F|${x??'<null>'}|${fclass(x).name}');
}