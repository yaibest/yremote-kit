# yremote-kit

手机应用里“远程画面”和“远程文件”两样组件，加上把 libyremote 合成给手机用的构建。从 YRemote 的手机应用里拆出来（2026-12-31），YRemote 和 ycode 都以 submodule 引用（`third_party/yremote-kit`），不反过来。仓库公开。

## 规矩

- **不认识具体的应用**：没有账号、设备列表、设置页，不写死应用名、包名、目录；程序的身份由应用给的 C 文件定（`engine/kit.cmake` 的 `IDENT`）。
- **没有自己的文字**：给人看的词、读屏念的词都由应用给（`FilesWord`、`BoardWords`）；加一个就在两边的枚举里都加，旁边写明意思，`examples/` 里补上英文。
- **规则不写在这里**：手势、按键、传输、重连、权限都在 libyremote 里用 C 写；Swift、Kotlin 只写界面和系统接口，`android/engine/src/main/c` 只是桥和画图。
- **两个系统一样**：接口的名字、状态、原因两边对得上；一边加了，另一边同一次也加。
- **每样库只有一份**：不发布预先编好的引擎；应用自己也用 libnpf 时和它在一个 CMake 工程里合着编，`tools/one-copy.sh` 查重复的符号。
- **公开仓库**：提交里不带密钥、签名用的团队号、真实地址、个人信息和本机路径；例子的地址只用 127.0.0.1，包名用 `org.example`。
- 其余（许可证、依赖、只看文档不看源码、一切有上限）和 YRemote 的 `CLAUDE.md` 相同。

## 目录

| 目录 | 内容 |
|---|---|
| `engine/` | `yremote_kit()`：libyremote 的控制端合成一个静态库；`kit.h` 是版本和 `yremote_kit_start()` |
| `ios/RemoteScreen/`、`ios/RemoteFiles/` | 两个静态 framework；`kit.yml` 给应用的 XcodeGen 工程 include |
| `android/engine/`、`screen/`、`files/` | 三个 Gradle 模块；C 的部分不自己出 `.so`，由 `jni.cmake` 编进应用的那一个 |
| `examples/` | 两个系统各一个最小的应用和它的界面测试；`grant-server.py` 充当应用在电脑上的那一半 |
| `docs/interface.md`、`docs/building.md` | 给用它的应用看：参数、状态、错误；怎么构建 |
| `tools/` | `build-engine.sh`、`one-copy.sh`；`build.sh`（引擎和两个例子都编一遍）；`check.sh`；`fetch-deps.sh` |

## 构建与测试

- `tools/check.sh`：版本、两边的词和原因对得上、没有私人的东西，几秒；`tools/build.sh`：引擎和两个例子。CI 跑这两样。
- 真的连一次在 YRemote 里跑（被控端在那边）：`tools/lab/kit-check.sh`（直连）、`kit-check.sh number`（经平台按编号）；改了组件还要跑 YRemote 的 `phone-ui.sh`、`phone-app.sh`、`phone-away.sh` 和 `android-*.sh`。
- 改了对外的接口：升 `engine/kit.h` 的版本，写进 `CHANGELOG.md`，改 `docs/interface.md`。
- libyremote 升了：`deps.lock` 跟着 YRemote 钉的提交走。
- 改的流程：在 submodule 里提交、推送 `main`，再在 YRemote、ycode 里提交新的指针。
