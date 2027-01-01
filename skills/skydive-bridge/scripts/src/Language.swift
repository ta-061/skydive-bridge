import Foundation

enum Language: Int, CaseIterable {
  case en, ja, zh, ko, es

  static func resolve(_ locale: String) -> Language {
    let prefix = locale.lowercased().prefix { !"-_.".contains($0) }
    return allCases.first { String(describing: $0) == prefix } ?? .en
  }

  static var current: Language {
    resolve(
      ProcessInfo.processInfo.environment["SKYDIVE_LANG"] ?? Locale.preferredLanguages.first ?? "en"
    )
  }
}

// Stable machine codes. Only the accompanying message is localized.
enum BridgeError: String, Error, CaseIterable {
  case usage, input, store, app, access, controls, busy, draft, uncertain, pending, review, storage,
    reported, released, preview, ready

  func message(_ language: Language) -> String {
    let strings: [String]
    switch self {
    case .usage:
      strings = [
        "Check the command and arguments.", "コマンドと引数を確認してください。", "请检查命令和参数。", "명령과 인수를 확인하세요.",
        "Comprueba el comando y los argumentos.",
      ]
    case .input:
      strings = [
        "Use one line of 1–800 UTF-16 units.", "1〜800 UTF-16単位の1行で指定してください。",
        "请输入一行，长度为 1–800 个 UTF-16 单元。", "한 줄로 1~800 UTF-16 단위를 입력하세요.",
        "Usa una línea de 1 a 800 unidades UTF-16.",
      ]
    case .store:
      strings = [
        "Cannot verify the Skydive task database.", "SkydiveのタスクDBを確認できません。", "无法验证 Skydive 任务数据库。",
        "Skydive 작업 DB를 확인할 수 없습니다.", "No se pudo verificar la base de datos de Skydive.",
      ]
    case .app:
      strings = [
        "Open the official Skydive app and check its version.", "公式のSkydiveを開き、バージョンを確認してください。",
        "请打开官方 Skydive 并检查版本。", "공식 Skydive를 열고 버전을 확인하세요.",
        "Abre Skydive oficial y comprueba su versión.",
      ]
    case .access:
      strings = [
        "Check Accessibility permission for the host.", "実行元のアクセシビリティ権限を確認してください。",
        "请检查宿主应用的辅助功能权限。", "실행 앱의 손쉬운 사용 권한을 확인하세요.",
        "Revisa el permiso de accesibilidad de la aplicación.",
      ]
    case .controls:
      strings = [
        "Text field not ready. An authorized run can reveal a hidden composer.",
        "入力欄を確認できません。非表示なら実行時に自動で表示を試みます。", "无法确认输入框。执行时可以尝试自动显示隐藏的输入框。",
        "입력란을 확인하지 못했습니다. 실행 시 숨겨진 입력란을 표시할 수 있습니다.",
        "Campo no disponible. Al ejecutar se intentará mostrar el campo oculto.",
      ]
    case .busy:
      strings = [
        "Another task may be running. Do not retry.", "別の操作が進行中の可能性があります。再送しないでください。",
        "可能有任务在运行，请勿重试。", "다른 작업이 진행 중일 수 있습니다. 재시도하지 마세요.",
        "Puede haber una tarea activa. No la repitas.",
      ]
    case .draft:
      strings = [
        "Check the draft and focus. No Return sent.", "下書きとフォーカスを確認してください。Enterは送信していません。",
        "请检查草稿和焦点。未发送回车。", "초안과 포커스를 확인하세요. Enter를 보내지 않았습니다.",
        "Revisa el borrador y el foco. No se pulsó Intro.",
      ]
    case .uncertain:
      strings = [
        "Outcome unknown. Inspect before any further action.", "結果不明です。次の操作の前に状態を確認してください。",
        "结果未知，请先核实。", "결과가 불분명합니다. 먼저 확인하세요.",
        "Resultado incierto. Compruébalo antes de continuar.",
      ]
    case .pending:
      strings = [
        "Outstanding task. Resume without resending.", "未確認の依頼があります。再送せずに結果を照会してください。",
        "有待确认任务，请查询结果，勿重发。", "미확인 작업이 있습니다. 재전송 없이 조회하세요.",
        "Tarea pendiente. Consulta el resultado sin reenviar.",
      ]
    case .review:
      strings = [
        "Check the task ID and inspect the outcome.", "依頼IDと操作結果を確認してください。", "请检查任务 ID 和执行结果。",
        "작업 ID와 결과를 확인하세요.", "Comprueba el ID y el resultado de la tarea.",
      ]
    case .storage:
      strings = [
        "Check private state directory permissions.", "状態保存先のアクセス権を確認してください。", "请检查状态目录权限。",
        "상태 폴더 권한을 확인하세요.", "Comprueba los permisos de la carpeta de estado.",
      ]
    case .reported:
      strings = [
        "Skydive reported success. Verify the result.", "Skydiveから完了報告がありました。結果を検証してください。",
        "Skydive 报告成功，请验证结果。", "Skydive가 성공을 보고했습니다. 결과를 확인하세요.",
        "Skydive informó de éxito. Verifica el resultado.",
      ]
    case .released:
      strings = [
        "Local hold cleared. No task cancelled.", "保留を解除しました。操作は取り消していません。", "已解除本地锁定，未取消任务。",
        "보류를 해제했습니다. 작업은 취소되지 않았습니다.", "Bloqueo local retirado. No se canceló la tarea.",
      ]
    case .preview:
      strings = ["Preview only.", "プレビューのみです。", "仅预览。", "미리보기입니다.", "Solo vista previa."]
    case .ready:
      strings = ["Ready.", "準備完了です。", "已就绪。", "준비되었습니다.", "Todo listo."]
    }
    return strings[language.rawValue]
  }
}

// Skydive may expose English accessibility labels even on localized systems.
// Keep matching independent of the language used in the terminal.
enum Control: CaseIterable {
  case session, stop, field, show

  var names: [String] {
    switch self {
    case .session: return ["Session", "セッション", "会话", "세션", "Sesión"]
    case .stop:
      return ["Stop Skydive", "Skydiveを停止", "停止 Skydive", "Skydive 중지", "Detener Skydive"]
    case .field: return ["Instructions", "指示", "指令", "지침", "Instrucciones"]
    case .show: return ["Show Composer", "入力欄を表示", "显示输入框", "입력창 보기", "Mostrar cuadro de texto"]
    }
  }

  func matches(_ value: String?) -> Bool {
    guard let value else { return false }
    return names.contains(value)
  }
}
