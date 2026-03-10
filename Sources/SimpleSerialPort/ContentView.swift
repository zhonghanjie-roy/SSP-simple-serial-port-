import SwiftUI

struct ContentView: View {
    @StateObject private var serial = SerialPortService()

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("macOS 串口工具")
                .font(.title2)
                .fontWeight(.semibold)

            HStack(alignment: .bottom, spacing: 12) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("串口")
                        .font(.headline)

                    Picker("串口", selection: $serial.selectedPath) {
                        if serial.availablePorts.isEmpty {
                            Text("无可用串口").tag("")
                        }

                        ForEach(serial.availablePorts, id: \.path) { port in
                            Text("\(port.name) (\(port.path))")
                                .tag(port.path)
                        }
                    }
                    .labelsHidden()
                    .frame(maxWidth: .infinity)
                    .disabled(serial.isConnected)
                }

                Button("刷新") {
                    serial.refreshPorts()
                }
            }

            HStack(alignment: .bottom, spacing: 12) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("波特率")
                        .font(.headline)

                    TextField("115200", text: $serial.baudRateText)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 140)
                        .disabled(serial.isConnected)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("当前状态")
                        .font(.headline)

                    Text(serial.isConnected ? "已连接" : "未连接")
                        .foregroundStyle(serial.isConnected ? .green : .secondary)
                }

                Spacer()

                Button(serial.isConnected ? "断开" : "连接") {
                    if serial.isConnected {
                        serial.disconnect()
                    } else {
                        serial.connect()
                    }
                }
                .frame(width: 100)
            }

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                Text("发送")
                    .font(.headline)

                HStack(spacing: 12) {
                    TextField("输入要发送的文本", text: $serial.sendText)
                        .textFieldStyle(.roundedBorder)
                        .disabled(serial.isConnected == false)
                        .onSubmit {
                            serial.sendCurrentText()
                        }

                    Button("发送") {
                        serial.sendCurrentText()
                    }
                    .disabled(serial.isConnected == false || serial.sendText.isEmpty)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("日志")
                    .font(.headline)

                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(serial.receiveLog.isEmpty ? "暂无日志" : serial.receiveLog)
                                .font(.system(.body, design: .monospaced))
                                .textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .topLeading)

                            Color.clear
                                .frame(height: 1)
                                .id("log-bottom")
                        }
                        .padding(12)
                    }
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color(nsColor: .separatorColor), lineWidth: 1)
                    )
                    .onChange(of: serial.receiveLog) { _ in
                        withAnimation(.easeOut(duration: 0.15)) {
                            proxy.scrollTo("log-bottom", anchor: .bottom)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(20)
        .frame(minWidth: 800, minHeight: 500)
    }
}
