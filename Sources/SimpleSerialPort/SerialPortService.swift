import Foundation
import ORSSerial

final class SerialPortService: NSObject, ObservableObject {
    @Published var availablePorts: [ORSSerialPort] = []
    @Published var selectedPath = ""
    @Published var baudRateText = "115200"
    @Published var isConnected = false
    @Published var receiveLog = ""
    @Published var sendText = ""

    private let portManager = ORSSerialPortManager.shared()
    private var serialPort: ORSSerialPort?
    private var isDisconnecting = false

    override init() {
        super.init()
        refreshPorts()
    }

    func refreshPorts() {
        let ports = portManager.availablePorts.sorted {
            ($0.name.lowercased(), $0.path) < ($1.name.lowercased(), $1.path)
        }

        availablePorts = ports

        if ports.contains(where: { $0.path == selectedPath }) == false {
            selectedPath = ports.first?.path ?? ""
        }

        if ports.isEmpty {
            appendLog("刷新串口列表：未发现可用串口")
        } else {
            appendLog("刷新串口列表：发现 \(ports.count) 个串口")
        }
    }

    func connect() {
        guard isConnected == false else {
            appendLog("连接请求被忽略：当前已连接")
            return
        }

        let path = selectedPath.trimmingCharacters(in: .whitespacesAndNewlines)
        guard path.isEmpty == false else {
            appendLog("连接失败：请先选择串口")
            return
        }

        let trimmedBaudRate = baudRateText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let baudRate = Int(trimmedBaudRate), baudRate > 0 else {
            appendLog("连接失败：波特率无效 -> \(baudRateText)")
            return
        }

        if let existingPort = serialPort, existingPort.isOpen {
            isDisconnecting = true
            _ = existingPort.close()
            isDisconnecting = false
        }

        serialPort?.delegate = nil
        serialPort = nil
        isConnected = false

        guard let port = ORSSerialPort(path: path) else {
            appendLog("连接失败：无法创建串口对象 -> \(path)")
            refreshPorts()
            return
        }

        port.baudRate = NSNumber(value: baudRate)
        port.parity = .none
        port.numberOfStopBits = 1
        port.usesRTSCTSFlowControl = false
        port.delegate = self

        serialPort = port
        appendLog("正在连接：\(portDisplayName(for: port)) @ \(baudRate)")
        port.open()
    }

    func disconnect() {
        guard let port = serialPort else {
            isConnected = false
            appendLog("断开请求被忽略：当前没有活动串口")
            return
        }

        if port.isOpen == false {
            cleanupDisconnectedPort(port, logMessage: "已断开：\(portDisplayName(for: port))")
            return
        }

        isDisconnecting = true
        let didClose = port.close()

        if didClose == false {
            isDisconnecting = false
            appendLog("断开失败：\(portDisplayName(for: port))")
        }
    }

    func sendCurrentText() {
        guard let port = serialPort, port.isOpen, isConnected else {
            appendLog("发送失败：串口未连接")
            return
        }

        guard sendText.isEmpty == false else {
            appendLog("发送失败：发送内容为空")
            return
        }

        guard let data = sendText.data(using: .utf8) else {
            appendLog("发送失败：文本无法编码为 UTF-8")
            return
        }

        if port.send(data) {
            appendLog("TX: \(sendText)")
        } else {
            appendLog("发送失败：\(sendText)")
        }
    }

    private func cleanupDisconnectedPort(_ port: ORSSerialPort, logMessage: String) {
        if serialPort?.path == port.path {
            serialPort?.delegate = nil
            serialPort = nil
        }

        isDisconnecting = false
        isConnected = false
        appendLog(logMessage)
        refreshPorts()
    }

    private func appendLog(_ message: String) {
        let line = "[\(Self.timestampFormatter.string(from: Date()))] \(message)"

        if receiveLog.isEmpty {
            receiveLog = line
        } else {
            receiveLog.append("\n\(line)")
        }
    }

    private func portDisplayName(for port: ORSSerialPort) -> String {
        "\(port.name) (\(port.path))"
    }

    private func hexString(from data: Data) -> String {
        data.map { String(format: "%02X", $0) }.joined(separator: " ")
    }

    private static let timestampFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter
    }()
}

extension SerialPortService: ORSSerialPortDelegate {
    func serialPortWasRemovedFromSystem(_ serialPort: ORSSerialPort) {
        cleanupDisconnectedPort(serialPort, logMessage: "串口已从系统移除：\(portDisplayName(for: serialPort))")
    }

    func serialPort(_ serialPort: ORSSerialPort, didReceive data: Data) {
        if let text = String(data: data, encoding: .utf8) {
            appendLog("RX: \(text)")
        } else {
            appendLog("RX(HEX): \(hexString(from: data))")
        }
    }

    func serialPort(_ serialPort: ORSSerialPort, didEncounterError error: Error) {
        appendLog("错误：\(error.localizedDescription)")
    }

    func serialPortWasOpened(_ serialPort: ORSSerialPort) {
        isConnected = true
        appendLog("连接成功：\(portDisplayName(for: serialPort))")
        refreshPorts()
    }

    func serialPortWasClosed(_ serialPort: ORSSerialPort) {
        let logMessage: String

        if isDisconnecting {
            logMessage = "已断开：\(portDisplayName(for: serialPort))"
        } else {
            logMessage = "串口已关闭：\(portDisplayName(for: serialPort))"
        }

        cleanupDisconnectedPort(serialPort, logMessage: logMessage)
    }
}
