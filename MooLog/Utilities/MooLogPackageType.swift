//
//  MooLogPackageType.swift
//  MooLog
//

import UniformTypeIdentifiers

extension UTType {
    static let mooLogProject = UTType(exportedAs: "com.mooyu.moolog-project", conformingTo: .package)
}

enum MooLogPackageType {
    static let fileExtension = "mlg"
    static let legacyFileExtension = "moolog"
}
