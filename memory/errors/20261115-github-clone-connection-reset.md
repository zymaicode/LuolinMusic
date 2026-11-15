# 2026-11-15 GitHub 克隆 Connection was reset
- 现象：git clone md3Music、EchoMusic 时 fatal: unable to access ... Recv failure: Connection was reset；lx 两仓同期直连成功。
- 根因：到 GitHub 的网络链路不稳定/被重置，非仓库不存在。
- 处理：改用镜像 git clone --depth 1 https://gh-proxy.com/https://github.com/<owner>/<repo>，成功后 git remote set-url origin 改回官方地址。
- 防再犯：克隆失败先重试一次，仍失败走 gh-proxy 镜像；克隆后核对 branch/HEAD/origin 并记录。
