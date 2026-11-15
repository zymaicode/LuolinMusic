# 20261115 T-001/T-002/T-003 项目分区、五项文档、开源克隆
- 目标：建立六大英文分区、五项文档体系，克隆 4 个参考仓库到 open-source 并设只读。
- 做法：分区 main-code/testing/toolchain/open-source/backup/memory；testing 下 9 个子区；backup 下 source-history + private-sensitive；根目录放 CLAUDE/AGENT/PRD/TRD/ARD 与 .gitignore（排除 backup/ 与 open-source/*/）。
- 结果：文档与分区完成；4 仓库克隆完成并设只读属性，origin 已修正回官方 GitHub 地址。
- 备注：lx 两仓直连成功；md3Music、EchoMusic 直连 GitHub 连接重置，经 gh-proxy.com 镜像克隆成功。详见 memory/errors/20261115-github-clone-connection-reset.md。
