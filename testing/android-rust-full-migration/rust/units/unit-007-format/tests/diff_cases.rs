use format_port::*;
#[test] fn diff(){
 assert_eq!(local_quality_label(Some("128")),Some("标准".to_string()));
 assert_eq!(local_quality_label(Some("320")),Some("高音质".to_string()));
 assert_eq!(local_quality_label(Some("flac")),Some("无损".to_string()));
 assert_eq!(local_quality_label(Some("high")),Some("Hi-Res".to_string()));
 assert_eq!(local_quality_label(Some("viper")),None);
 assert_eq!(local_quality_label(None),None);
 assert_eq!(format_file_size(0),"");
 assert_eq!(format_file_size(-1),"");
 assert_eq!(format_file_size(512),"1KB");
 assert_eq!(format_file_size(1024),"1KB");
 assert_eq!(format_file_size(1048576),"1MB");
 assert_eq!(format_file_size(2097152),"2MB");
 let lines=[0i64,1000,2500,5000];
 assert_eq!(find_line_index(&lines,0),0);
 assert_eq!(find_line_index(&lines,999),0);
 assert_eq!(find_line_index(&lines,1000),1);
 assert_eq!(find_line_index(&lines,2499),1);
 assert_eq!(find_line_index(&lines,5000),3);
 assert_eq!(find_line_index(&lines,6000),3);
}