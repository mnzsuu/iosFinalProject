//
//  TxtViewController.swift
//  Haru
//
//  Created by Minsoo Kim on 5/31/26.
//

import UIKit
import PhotosUI

class TxtViewController: UIViewController, PHPickerViewControllerDelegate {
    @IBOutlet var dateLabel: UILabel!
    @IBOutlet var imageViews: [UIImageView]!
    
    @IBOutlet var textView: UITextView!
    
    
    var selectedDateComponents: DateComponents?
    var selectedImageIndex: Int = 0
    var isReplacing: Bool = false
    private var filledSlots: Set<Int> = []
    // 현재 날짜에 저장된 기존 일기 (없으면 nil → 새 일기, 있으면 수정/삭제 대상)
    var receivedEntry: DiaryEntry?

    override func viewDidLoad() {
        super.viewDidLoad()

        for imageView in imageViews {
            imageView.isUserInteractionEnabled = true
            let tap = UITapGestureRecognizer(target: self, action: #selector(imageTapped(_:)))
            imageView.addGestureRecognizer(tap)
        }

        // 텍스트뷰 외 다른 영역 탭 시 키보드 내리기
        // cancelsTouchesInView: false → 다른 터치 이벤트(이미지뷰 탭 등)가 차단되지 않도록 설정
        let tapToDismiss = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tapToDismiss.cancelsTouchesInView = false
        view.addGestureRecognizer(tapToDismiss)

        if let dateComponents = selectedDateComponents,
           let date = Calendar.current.date(from: dateComponents) {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "ko_KR")
            formatter.dateFormat = "yyyy년 M월 d일"
            dateLabel.text = formatter.string(from: date)

            // 선택한 날짜와 같은 날의 일기를 전체 목록에서 검색
            let calendar = Calendar.current
            receivedEntry = DiaryStore.shared.loadDiaries().first {
                calendar.isDate($0.date, inSameDayAs: date)
            }
        }

        // 기존 일기가 있으면 텍스트와 이미지를 화면에 자동으로 로드
        if let entry = receivedEntry {
            textView.text = entry.text
            for (index, fileName) in entry.imageFileNames.enumerated() {
                // 파일명으로 Documents에서 이미지 불러와서 해당 슬롯에 표시
                imageViews[index].image = DiaryStore.shared.loadImage(fileName: fileName)
                // filledSlots에 추가해야 탭 시 변경/삭제 액션시트가 정상 동작함
                filledSlots.insert(index)
            }
        }
    }
    
    @IBAction func btnSave(_ sender: UIButton) {
        guard let dateComponents = selectedDateComponents,
              let date = Calendar.current.date(from: dateComponents) else { return }

        // filledSlots의 이미지를 DiaryStore에 저장하고 파일명 수집
        var imageFileNames: [String] = []
        for index in filledSlots.sorted() {
            guard let image = imageViews[index].image else { continue }
            let fileName = UUID().uuidString + ".jpg"
            DiaryStore.shared.saveImage(image, fileName: fileName)
            imageFileNames.append(fileName)
        }

        if let existing = receivedEntry {
            // 기존 일기 수정 — id를 유지한 채 내용만 교체
            let updated = DiaryEntry(
                id: existing.id,
                date: date,
                text: textView.text ?? "",
                imageFileNames: imageFileNames
            )
            DiaryStore.shared.updateDiary(updated)
        } else {
            // 새 일기 저장 — 새 UUID 생성
            let entry = DiaryEntry(
                id: UUID(),
                date: date,
                text: textView.text ?? "",
                imageFileNames: imageFileNames
            )
            DiaryStore.shared.saveDiary(entry)
        }

        navigationController?.popViewController(animated: true)
    }
    
    @IBAction func barBtnDelete(_ sender: UIBarButtonItem) {
        // 기존 일기가 없으면 삭제할 것이 없으므로 바로 리턴
        guard let entry = receivedEntry else { return }

        // 실수로 삭제하는 것을 방지하기 위해 확인 알럿 표시
        let alert = UIAlertController(title: "일기 삭제", message: "정말 삭제하시겠어요?", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "삭제", style: .destructive) { _ in
            DiaryStore.shared.deleteDiary(entry)
            self.navigationController?.popViewController(animated: true)
        })
        alert.addAction(UIAlertAction(title: "취소", style: .cancel))
        present(alert, animated: true)
    }
    
    

    @objc func dismissKeyboard() {
        // 현재 키보드를 띄운 뷰(textView)의 포커스를 해제 → 키보드 내려감
        view.endEditing(true)
    }

    @objc func imageTapped(_ sender: UITapGestureRecognizer) {
        // 키보드가 올라와 있으면 이미지 액션 대신 키보드만 내리고 종료
        // 텍스트뷰 외부를 탭했을 때 의도치 않게 얼럿이 뜨는 것을 방지
        if textView.isFirstResponder {
            textView.resignFirstResponder()
            return
        }

        guard let tappedView = sender.view as? UIImageView,
              let index = imageViews.firstIndex(of: tappedView) else { return }
        selectedImageIndex = index

        if filledSlots.contains(index) {
            let alert = UIAlertController(title: nil, message: nil, preferredStyle: .actionSheet)
            alert.addAction(UIAlertAction(title: "변경", style: .default) { _ in
                self.isReplacing = true
                self.openPicker()
            })
            alert.addAction(UIAlertAction(title: "삭제", style: .destructive) { _ in
                self.imageViews[self.selectedImageIndex].image = UIImage(systemName: "photo")
                self.filledSlots.remove(self.selectedImageIndex)
            })
            alert.addAction(UIAlertAction(title: "취소", style: .cancel))
            present(alert, animated: true)
        } else {
            isReplacing = false
            openPicker()
        }
    }

    func openPicker() {
        var config = PHPickerConfiguration()
        config.filter = .images
        config.selectionLimit = isReplacing ? 1 : 3 - filledSlots.count
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = self
        present(picker, animated: true)
    }

    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        guard !results.isEmpty else { return }

        if isReplacing {
            guard let result = results.first else { return }
            result.itemProvider.loadObject(ofClass: UIImage.self) { [weak self] object, _ in
                guard let self, let image = object as? UIImage else { return }
                DispatchQueue.main.async {
                    self.imageViews[self.selectedImageIndex].image = image
                    self.filledSlots.insert(self.selectedImageIndex)
                }
            }
        } else {
            let emptyIndices = [0, 1, 2].filter { !filledSlots.contains($0) }
            for (i, result) in results.enumerated() {
                guard i < emptyIndices.count else { break }
                let targetIndex = emptyIndices[i]
                result.itemProvider.loadObject(ofClass: UIImage.self) { [weak self] object, _ in
                    guard let self, let image = object as? UIImage else { return }
                    DispatchQueue.main.async {
                        self.imageViews[targetIndex].image = image
                        self.filledSlots.insert(targetIndex)
                    }
                }
            }
        }
    }

    /*
    // MARK: - Navigation

    // In a storyboard-based application, you will often want to do a little preparation before navigation
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        // Get the new view controller using segue.destination.
        // Pass the selected object to the new view controller.
    }
    */

}
