//
//  DiaryEntry.swift
//  Haru
//
//  Created by Minsoo Kim on 6/1/26.
//

import Foundation

struct DiaryEntry: Codable {
    var id: UUID
    var date: Date
    var text: String
    var imageFileNames: [String]
}
