//
//  ViewController.swift
//  Haru
//
//  Created by Minsoo Kim on 5/31/26.
//

import UIKit

// UICalendarViewDelegate: 캘린더 장식(decoration) 제공
// UICalendarSelectionSingleDateDelegate: 날짜 선택 이벤트 수신
class ViewController: UIViewController, UICalendarViewDelegate, UICalendarSelectionSingleDateDelegate {

    // 스토리보드의 UICalendarView와 연결 여기
    @IBOutlet var calendarView: UICalendarView!

    // 사용자가 선택한 날짜를 저장 (미선택 상태는 nil)
    var selectedDateComponents: DateComponents?

    override func viewDidLoad() {
        super.viewDidLoad()
        setupCalendar()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)

        // 저장된 모든 일기의 날짜를 DateComponents 배열로 변환
        let calendar = Calendar.current
        var dateComponents = DiaryStore.shared.loadDiaries().map {
            // Date → DateComponents (년/월/일만 추출, 시간 정보 제외)
            calendar.dateComponents([.year, .month, .day], from: $0.date)
        }

        // 선택한 날짜도 포함 — 일기 삭제 후 돌아왔을 때 해당 날짜 점이 사라지도록
        // 삭제된 날짜는 loadDiaries()에 없어서 decorationFor가 nil을 반환 → 점 제거됨
        if let selected = selectedDateComponents {
            dateComponents.append(selected)
        }

        // 일기가 있는 날짜 + 선택한 날짜의 장식을 다시 그림
        calendarView.reloadDecorations(forDateComponents: dateComponents, animated: true)
    }

    func setupCalendar() {
        // delegate를 먼저 연결해야 캘린더가 월을 올바르게 로드함 (순서 중요)
        calendarView.locale = Locale(identifier: "ko_KR")
        calendarView.delegate = self
        // 날짜 하나만 선택할 수 있는 선택기 생성 후 캘린더에 등록
        let selection = UICalendarSelectionSingleDate(delegate: self)
        calendarView.selectionBehavior = selection
    }

    // UICalendarViewDelegate — 일기가 있는 날짜에 점 표시
    func calendarView(_ calendarView: UICalendarView, decorationFor dateComponents: DateComponents) -> UICalendarView.Decoration? {
        // 전체 일기 목록에서 해당 날짜와 같은 날의 일기가 있는지 확인
        let calendar = Calendar.current
        let hasDiary = DiaryStore.shared.loadDiaries().contains {
            guard let date = calendar.date(from: dateComponents) else { return false }
            return calendar.isDate($0.date, inSameDayAs: date)
        }

        // 일기가 있으면 기본 점 장식 반환, 없으면 nil
        return hasDiary ? .default() : nil
    }

    // 세그웨이 실행 전 호출 — false 반환하면 화면 전환 차단
    override func shouldPerformSegue(withIdentifier identifier: String, sender: Any?) -> Bool {
        if identifier == "selectDate" {
            if selectedDateComponents == nil {
                let alert = UIAlertController(
                    title: "날짜를 선택해주세요",
                    message: nil,
                    preferredStyle: .alert
                )
                alert.addAction(UIAlertAction(title: "확인", style: .default))
                present(alert, animated: true)
                return false
            }
        }
        return true
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "selectDate" {
            let destination = segue.destination as! TxtViewController
            destination.selectedDateComponents = selectedDateComponents
        }
    }

    // 날짜를 탭할 때 호출 — 선택된 날짜를 변수에 저장
    func dateSelection(_ selection: UICalendarSelectionSingleDate,
                       didSelectDate dateComponents: DateComponents?) {
        selectedDateComponents = dateComponents
    }

    // 선택 가능한 날짜 제어 — true면 모든 날짜 선택 허용
    func dateSelection(_ selection: UICalendarSelectionSingleDate,
                       canSelectDate dateComponents: DateComponents?) -> Bool {
        return true
    }
}


