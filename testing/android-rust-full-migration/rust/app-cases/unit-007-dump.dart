String? label(String? q){switch(q){case '128':return '标准';case '320':return '高音质';case 'flac':return '无损';case 'high':return 'Hi-Res';default:return null;}}
String size(int b){if(b<=0)return '';if(b<1024*1024)return '${(b/1024).toStringAsFixed(0)}KB';return '${(b/(1024*1024)).toStringAsFixed(0)}MB';}
int find(List<int> lines,int pos){int lo=0,hi=lines.length-1,idx=-1;while(lo<=hi){final mid=(lo+hi)>>1;if(lines[mid]<=pos){idx=mid;lo=mid+1;}else hi=mid-1;}return idx;}
void main(){for(final q in ['128','320','flac','high','viper',null])print('Q|${q??'<null>'}|${label(q)??'<null>'}');
for(final b in [0,-1,512,1024,1048576,2097152])print('S|$b|${size(b)}');
final lines=[0,1000,2500,5000];for(final p in [0,999,1000,2499,5000,6000])print('L|$p|${find(lines,p)}');}