use lyric_timeline_port::*;
#[test] fn diff_timeline(){
  assert_eq!(display_position(1000,200),800); assert_eq!(seek_position(1000,200),1200);
  assert_eq!(display_position(500,1000),0); assert_eq!(seek_position(500,1000),1500);
  assert_eq!(display_position(0,0),0); assert_eq!(seek_position(0,0),0);
  assert_eq!(display_position(3000,-500),3500); assert_eq!(seek_position(3000,-500),2500);
  assert_eq!(display_position(100,-100),200); assert_eq!(seek_position(100,-100),0);
}