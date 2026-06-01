//
//  DiaryStore.swift
//  Haru
//
//  Created by Minsoo Kim on 6/1/26.
//

import UIKit

class DiaryStore {
    static let shared = DiaryStore()
    private var diaries: [DiaryEntry] = []

    // Documents 디렉토리의 diaries.json 경로
    private let fileURL: URL = {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documents.appendingPathComponent("diaries.json")
    }()

    private init() {
        // 앱 시작 시 저장된 일기 목록 불러오기
        if let data = try? Data(contentsOf: fileURL),
           let saved = try? JSONDecoder().decode([DiaryEntry].self, from: data) {
            diaries = saved
        }
    }

    // diaries 배열을 JSON으로 인코딩해서 diaries.json에 저장
    private func persist() {
        if let data = try? JSONEncoder().encode(diaries) {
            try? data.write(to: fileURL)
        }
    }

    // 새 일기 추가
    func saveDiary(_ entry: DiaryEntry) {
        diaries.append(entry)
        persist()
    }

    // 전체 일기 목록 반환
    func loadDiaries() -> [DiaryEntry] {
        return diaries
    }

    // id로 찾아서 삭제 후 JSON 저장
    func deleteDiary(_ entry: DiaryEntry) {
        diaries.removeAll { $0.id == entry.id }
        persist()
    }

    // id로 기존 일기를 찾아 내용만 교체 후 JSON 저장
    func updateDiary(_ entry: DiaryEntry) {
        if let index = diaries.firstIndex(where: { $0.id == entry.id }) {
            diaries[index] = entry
            persist()
        }
    }

    // 이미지를 Documents 디렉토리에 JPEG 파일로 저장
    func saveImage(_ image: UIImage, fileName: String) {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let fileURL = documents.appendingPathComponent(fileName)
        if let data = image.jpegData(compressionQuality: 0.8) {
            try? data.write(to: fileURL)
        }
    }

    // 파일명으로 Documents에서 이미지 불러오기
    func loadImage(fileName: String) -> UIImage? {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let fileURL = documents.appendingPathComponent(fileName)
        return UIImage(contentsOfFile: fileURL.path)
    }
}
