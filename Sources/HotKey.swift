import Foundation
import Carbon.HIToolbox

final class HotKeyManager {
    struct Preset: Identifiable, Equatable {
        let id: String
        let title: String
        let readable: String
        let keyCode: UInt32
        let modifiers: UInt32
        let keys: [String]
    }

    static let shared = HotKeyManager()

    static let presets: [Preset] = [
        Preset(id: "option-space", title: "⌥ Space", readable: "Option + Space", keyCode: UInt32(kVK_Space), modifiers: UInt32(optionKey), keys: ["⌥", "Space"]),
        Preset(id: "option-command-k", title: "⌥ ⌘ K", readable: "Option + Command + K", keyCode: UInt32(kVK_ANSI_K), modifiers: UInt32(optionKey | cmdKey), keys: ["⌥", "⌘", "K"]),
        Preset(id: "control-option-space", title: "⌃ ⌥ Space", readable: "Control + Option + Space", keyCode: UInt32(kVK_Space), modifiers: UInt32(controlKey | optionKey), keys: ["⌃", "⌥", "Space"]),
        Preset(id: "option-command-space", title: "⌥ ⌘ Space", readable: "Option + Command + Space", keyCode: UInt32(kVK_Space), modifiers: UInt32(optionKey | cmdKey), keys: ["⌥", "⌘", "Space"])
    ]

    static let defaultPreset = presets[0]

    static func preset(id: String) -> Preset? {
        presets.first { $0.id == id }
    }

    private var hotKeyRef: EventHotKeyRef?
    private var handlerRef: EventHandlerRef?
    private var activePreset: Preset?
    private var onPressed: (() -> Void)?

    private init() {}

    func start(preset: Preset, onPressed: @escaping () -> Void) {
        self.onPressed = onPressed
        if handlerRef == nil {
            var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
            InstallEventHandler(
                GetApplicationEventTarget(),
                keydeckHotKeyHandler,
                1,
                &eventType,
                Unmanaged.passUnretained(self).toOpaque(),
                &handlerRef
            )
        }
        _ = register(preset)
    }

    @discardableResult
    func applyPreset(_ preset: Preset) -> Bool {
        if activePreset == preset, hotKeyRef != nil {
            return true
        }
        let previous = activePreset
        unregister()
        if register(preset) {
            return true
        }
        if let previous {
            _ = register(previous)
        }
        return false
    }

    private func register(_ preset: Preset) -> Bool {
        var ref: EventHotKeyRef?
        let hotKeyID = EventHotKeyID(signature: OSType(0x4B455944), id: 1)
        let status = RegisterEventHotKey(
            preset.keyCode,
            preset.modifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &ref
        )
        guard status == noErr, let ref else { return false }
        hotKeyRef = ref
        activePreset = preset
        return true
    }

    private func unregister() {
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
        }
        hotKeyRef = nil
        activePreset = nil
    }

    fileprivate func handlePressed() {
        onPressed?()
    }

    deinit {
        unregister()
        if let handlerRef {
            RemoveEventHandler(handlerRef)
        }
    }
}

private let keydeckHotKeyHandler: EventHandlerUPP = { _, event, userData in
    guard let event, let userData else { return OSStatus(eventNotHandledErr) }
    var hotKeyID = EventHotKeyID()
    let status = GetEventParameter(
        event,
        EventParamName(kEventParamDirectObject),
        EventParamType(typeEventHotKeyID),
        nil,
        MemoryLayout<EventHotKeyID>.size,
        nil,
        &hotKeyID
    )
    guard status == noErr else { return status }
    let manager = Unmanaged<HotKeyManager>.fromOpaque(userData).takeUnretainedValue()
    DispatchQueue.main.async {
        manager.handlePressed()
    }
    return noErr
}
