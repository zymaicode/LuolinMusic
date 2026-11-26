//! luolin_rust_app — 安卓端 Rust 全量迁移的 front door。
//! 按 rust-anything/whole-app.md：拥有入口，未迁单元回退到原程序。
//! 当前 unit-001(kugou_server) 已是 Rust，直接接入；其余单元后续逐单元 wire。

use clap::{Parser, Subcommand};

#[derive(Parser, Debug)]
#[command(name = "luolin_rust_app", about = "LuolinMusic Rust front door")]
struct Cli {
    #[command(subcommand)]
    cmd: Option<Cmd>,
    /// 启动本地 API 服务并打印端口（unit-001 已迁单元）
    #[arg(long)]
    serve: bool,

    /// 服务监听端口，0=随机
    #[arg(long, default_value_t = 0)]
    port: i32,

    /// 数据目录
    #[arg(long, default_value = ".")]
    data_dir: String,
}

#[derive(Subcommand, Debug)]
enum Cmd {
    /// unit-002: normalizeForMatch 等价实现
    Normalize { input: String },
    /// unit-002: bigramSimilarity 等价实现
    Similarity { a: String, b: String },
    /// unit-004: candidate pool variantOf
    Variant { title: String },
    /// unit-004: quality rank
    QualityRank { q: String },
    /// unit-005: probe classify
    Probe { status: i32, content_type: String },
    /// unit-006: 歌词时间轴转换
    LyricPos { pos_ms: i64, offset_ms: i64 },
    /// unit-003: 最佳匹配（简化：本地标题/歌手/时长ms + 单个候选hash/title/artist/durSec）
    PickBest { local_title: String, local_artist: String, local_dur_ms: i64,
               cand_hash: String, cand_title: String, cand_artist: String, cand_dur: i64 },
}

/// [Luolin] kill switch：original=回退到原Dart行为（占位），否则用Rust单元。
fn unit_mode(unit: &str) -> String {
    std::env::var(format!("RUST_ANYTHING_UNIT_{}", unit)).unwrap_or_else(|_| "rust".into())
}

fn main() {
    let cli = Cli::parse();
    if cli.serve {
        let dir = std::ffi::CString::new(cli.data_dir.clone()).unwrap();
        let port = unsafe { kugou_server::start_server(cli.port, dir.as_ptr()) };
        if port == 0 {
            eprintln!("failed to start server");
            std::process::exit(1);
        }
        println!("PORT={}", port);
        // 保持运行直到 Ctrl-C
        loop { std::thread::sleep(std::time::Duration::from_secs(3600)); }
    } else if let Some(cmd) = cli.cmd {
        match cmd {
            Cmd::Normalize { input } => {
                let mode = unit_mode("SONG_MATCH");
                if mode == "original" {
                    // 回退桩：真实回退由 Dart 侧执行；CLI 输出标记供验证。
                    println!("FALLBACK|{}", input);
                } else {
                    println!("{}", song_match_port::normalize_for_match(&input));
                }
            }
            Cmd::LyricPos { pos_ms, offset_ms } => println!("{}", lyric_timeline_port::display_position(pos_ms, offset_ms)),
            Cmd::PickBest { local_title, local_artist, local_dur_ms, cand_hash, cand_title, cand_artist, cand_dur } => { let cs=[pick_best_port::Candidate{hash:cand_hash.clone(),title:cand_title.clone(),artist:cand_artist.clone(),dur_sec:cand_dur}]; println!("{}", pick_best_port::pick_best(&local_title,&local_artist,local_dur_ms,&cs)); },
            Cmd::Variant { title } => println!("{}", candidate_pool_port::variant_of(&title)),
            Cmd::QualityRank { q } => println!("{}", candidate_pool_port::quality_rank(Some(&q))),
            Cmd::Probe { status, content_type } => println!("{:?}", probe_classify_port::classify(status, &content_type)),
            Cmd::Similarity { a, b } => {
                let mode = unit_mode("SONG_MATCH");
                if mode == "original" {
                    println!("FALLBACK|{}|{}", a, b);
                } else {
                    println!("{}", song_match_port::dart_double_to_string(song_match_port::bigram_similarity(&a, &b)));
                }
            }
        }
    } else {
        println!("LuolinMusic Rust front door — use --serve or a subcommand");
    }
}
