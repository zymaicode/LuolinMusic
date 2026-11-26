final _noise=RegExp(r'[\s\p{P}\p{S}]',unicode:true);
String norm(String raw){final b=StringBuffer();for(final r in raw.toLowerCase().runes){final c=String.fromCharCode(r);if(_noise.hasMatch(c))continue;b.write(c);}return b.toString();}
String recordingId(String title,String artist,int sec)=>norm(title)+'|'+norm(artist)+'|'+sec.toString();
String variantOf(String title){final t=title.toLowerCase();for(final v in const ['live','伴奏','翻唱','remix','加速','dj','cover','现场'])if(t.contains(v))return v;return '';}
int qualityRank(String? q){switch(q){case 'flac24bit':case 'flac':case '无损音质':return 4;case '320k':case '高音质':return 3;case '128k':case '标准音质':return 2;default:return 1;}}
int score(String bt,String ba,int bdur,String balbum,String? bq,String ct,String ca,int cdur,String calbum,String? cq){
  var s=0;final t=norm(bt),t2=norm(ct);if(t==t2)s+=40;
  final a=norm(ba),a2=norm(ca);if(a.isNotEmpty&&a2.isNotEmpty&&(a.contains(a2)||a2.contains(a)))s+=25;
  final diff=(bdur-cdur).abs();if(diff<=3)s+=20;else if(diff<=8)s+=8;else return 0;
  if(balbum.isNotEmpty&&balbum==calbum)s+=10;if(qualityRank(cq)>=qualityRank(bq))s+=5;return s;}
void main(){
  final List<List<dynamic>> ids=[['晴天','周杰伦',269],['晴天 (Live)','周杰伦',269],['周杰伦 - 晴天','周杰伦',269],['🎵Music🎵','未知艺术家',180]];
  for(final x in ids)print('R|${x[0]}|${x[1]}|${x[2]}|'+recordingId(x[0] as String,x[1] as String,x[2] as int));
  for(final t in ['晴天','晴天 (Live)','Live版','伴奏','晴天Remix','晴天COVER','正常'])print('V|$t|'+variantOf(t));
  final List<List<dynamic>> sc=[['晴天','周杰伦',269,'叶惠美','128k','晴天','周杰伦',269,'叶惠美','flac'],
    ['晴天','周杰伦',269,'叶惠美','flac','晴天 (Live)','周杰伦',271,'其他','128k'],
    ['晴天','周杰伦',269,'叶惠美','320k','晴天','周杰伦',280,'叶惠美','128k'],
    ['A','X',100,'al','128k','B','Y',90,'al2','flac']];
  for(final x in sc)print('C|'+score(x[0] as String,x[1] as String,x[2] as int,x[3] as String,x[4] as String?,x[5] as String,x[6] as String,x[7] as int,x[8] as String,x[9] as String?).toString());
}