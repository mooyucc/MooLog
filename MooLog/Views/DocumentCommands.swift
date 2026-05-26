//
//  DocumentCommands.swift
//  MooLog
//

import SwiftUI

struct DocumentCommands: Commands {
    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("新建工作区…") {
                NotificationCenter.default.post(name: .documentCommandNew, object: nil)
            }
            .keyboardShortcut("n")

            Button("打开…") {
                NotificationCenter.default.post(name: .documentCommandOpen, object: nil)
            }
            .keyboardShortcut("o")
        }

        CommandGroup(replacing: .saveItem) {
            Button("存储") {
                NotificationCenter.default.post(name: .documentCommandSave, object: nil)
            }
            .keyboardShortcut("s")

            Button("存储为…") {
                NotificationCenter.default.post(name: .documentCommandSaveAs, object: nil)
            }
            .keyboardShortcut("S", modifiers: [.command, .shift])
        }

        CommandGroup(after: .saveItem) {
            Button("关闭") {
                NotificationCenter.default.post(name: .documentCommandClose, object: nil)
            }
            .keyboardShortcut("w", modifiers: [.command])
        }
    }
}
