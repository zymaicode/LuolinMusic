final _noise=RegExp(r'[\s\p{P}\p{S}]',unicode:true);
String norm(String raw){final b=StringBuffer();for(final r in raw.toLowerCase().runes){final c=String.fromCharCode(r);if(_noise.hasMatch(c))continue;b.write(c);}return b.toString();}
double sim(String a,String b){if(a.isEmpty||b.isEmpty)return 0;if(a==b)return 1;if(a.length<2||b.length<2)return a==b?1:0;final g=<String,int>{};for(var i=0;i<a.length-1;i++){final k=a.substring(i,i+2);g[k]=(g[k]??0)+1;}var h=0;for(var i=0;i<b.length-1;i++){final k=b.substring(i,i+2);final c=g[k];if(c!=null&&c>0){h++;g[k]=c-1;}}return 2*h/(a.length-1+b.length-1);}
bool unknown(String? a){if(a==null)return true;final v=a.trim();return v.isEmpty||v=='未知歌手'||v=='未知艺术家';}
int pick(String lt,String la,int ldur,List<Map> cands){
  final nt=norm(lt);if(nt.isEmpty)return -1;final ua=unknown(la);final na=ua?'':norm(la);
  int best=-1;double bs=0;
  for(var i=0;i<cands.length;i++){final c=cands[i];final hash=c['hash']??'';if(hash.isEmpty)continue;
    final ct=norm(c['title']??'');if(ct.isEmpty)continue;final ts=sim(nt,ct);if(ts<0.85)continue;
    final ca=norm(c['artist']??'');final ok=ua||ca.isEmpty||ca==na||ca.contains(na)||na.contains(ca);if(!ok)continue;
    final cd=(c['dur']??0)*1000;if(cd==0||ldur==0)continue;final diff=(cd-ldur).abs();if(diff>2000)continue;
    final ds=1-(diff/2000.0).clamp(0.0,1.0);final as=ua?0.5:(ca.isEmpty?0.4:1.0);final sc=ts*0.6+as*0.25+ds*0.15;
    if(sc>bs){bs=sc;best=i;}}return best;}
void main(){
  final List<List<dynamic>> groups=[
    ['晴天','周杰伦',269000,[{'hash':'h1','title':'晴天','artist':'周杰伦','dur':269},{'hash':'h2','title':'晴天 (Live)','artist':'周杰伦','dur':271}]],
    ['晴天','未知艺术家',269000,[{'hash':'h1','title':'晴天','artist':'周杰伦','dur':269}]],
    ['晴天','周杰伦',269000,[{'hash':'h1','title':'晴天','artist':'其他','dur':269},{'hash':'h2','title':'晴天','artist':'周杰伦','dur':280}]],
    ['','周杰伦',269000,[{'hash':'h1','title':'晴天','artist':'周杰伦','dur':269}]],
  ];
  for(final g in groups)print('P|'+pick(g[0] as String,g[1] as String,g[2] as int,(g[3] as List).cast<Map>()).toString());
}