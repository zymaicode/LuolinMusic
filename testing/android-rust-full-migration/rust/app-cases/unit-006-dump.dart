import 'dart:math' show max;
int disp(int pos,int off)=>max(0,pos-off);
int seek(int ts,int off)=>max(0,ts+off);
void main(){for(final x in [[1000,200],[500,1000],[0,0],[3000,-500],[100,-100]])print('D|${x[0]}|${x[1]}|${disp(x[0],x[1])}|${seek(x[0],x[1])}');}