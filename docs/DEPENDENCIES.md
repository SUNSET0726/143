# 依赖与替代方案

## 核心
Operit、工作流、Shizuku/shell、Ubuntu terminal/Python 3。模板引用当前会话并向当前角色发气泡，不绑定私人 chat ID。

## 视觉参考实现
我们的设备使用 llama.cpp 多模态模型 + Tesseract OCR，目录约 3.5GB。市场包不内嵌大模型。使用者可以：
1. 把同类本地视觉命令接到 `vision_adapter.sh`；
2. 接自己的 HTTP 视觉 API；
3. 保留空适配器，仅用 UI 文本和设备状态。

适配协议：`vision_adapter.sh 图片绝对路径`，stdout 输出描述，空结果输出 `None` 或空串。

## 相机参考实现
我们的设备使用独立静默相机 App。市场包只给适配协议，不强制安装。适配协议：`camera_adapter.sh` 完成一次拍摄后，stdout 只输出照片绝对路径；失败保持空输出。

## 已去除的私人内容
私人称呼、角色提示词、个人时间窗、私有心声/通知/看世界路径、固定聊天 ID 与控制文案均未随包分发。
