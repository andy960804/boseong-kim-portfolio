import CoreGraphics
import CoreText
import Foundation

let pageWidth: CGFloat = 595.28
let pageHeight: CGFloat = 841.89
let margin: CGFloat = 47
let right = pageWidth - margin
let contentWidth = right - margin
var page = CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)

let output = URL(fileURLWithPath: CommandLine.arguments[1])
let mapURL = URL(fileURLWithPath: CommandLine.arguments[2])
let metadata = [
    kCGPDFContextTitle as String: "포트폴리오_김보성",
    kCGPDFContextAuthor as String: "김보성",
    kCGPDFContextSubject as String: "DX 엔지니어 경력 및 프로젝트 요약",
]
let pdf = CGContext(output as CFURL, mediaBox: &page, metadata as CFDictionary)!

let ink = 0x172c28
let muted = 0x455651
let accent = 0x18594a
let divider = 0xcbd8d2
let regular = "AppleSDGothicNeo-Regular"
let semibold = "AppleSDGothicNeo-SemiBold"
let bold = "AppleSDGothicNeo-Bold"
let fontKey = NSAttributedString.Key(kCTFontAttributeName as String)
let colorKey = NSAttributedString.Key(kCTForegroundColorAttributeName as String)
let ligatureKey = NSAttributedString.Key(kCTLigatureAttributeName as String)
var unicodeByFont = [String: [String: String]]()

func color(_ hex: Int) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 255) / 255,
            green: CGFloat((hex >> 8) & 255) / 255,
            blue: CGFloat(hex & 255) / 255, alpha: 1)
}

func rule(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ tone: Int = divider, thickness: CGFloat = 0.6) {
    pdf.setFillColor(color(tone))
    pdf.fill(CGRect(x: x, y: pageHeight - y, width: width, height: thickness))
}

@discardableResult
func text(_ value: String, _ x: CGFloat, _ baseline: CGFloat, _ size: CGFloat,
          _ weight: String = regular, _ tone: Int = ink, rightAligned: Bool = false,
          maxWidth: CGFloat? = nil) -> CGFloat {
    let font = CTFontCreateWithName(weight as CFString, size, nil)
    precondition(CTFontCopyPostScriptName(font) as String == weight)
    var fontMap = unicodeByFont[weight, default: [:]]
    for character in value.unicodeScalars {
        var unit = UInt16(character.value)
        var glyph: CGGlyph = 0
        precondition(CTFontGetGlyphsForCharacters(font, &unit, &glyph, 1), String(character))
        let key = String(glyph)
        let value = String(character)
        precondition(fontMap[key] == nil || fontMap[key] == value, "Ambiguous glyph: \(key)")
        fontMap[key] = value
    }
    unicodeByFont[weight] = fontMap

    let styled = NSAttributedString(string: value, attributes: [
        fontKey: font, colorKey: color(tone), ligatureKey: 0,
    ])
    let line = CTLineCreateWithAttributedString(styled)
    let width = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
    let left = rightAligned ? x - width : x
    precondition(left >= margin - 1 && left + width <= right + 1, "Outside page margins: \(value)")
    if let maxWidth { precondition(width <= maxWidth, "Too wide at \(width) for \(maxWidth): \(value)") }

    pdf.saveGState()
    pdf.textMatrix = .identity
    pdf.textPosition = CGPoint(x: left, y: pageHeight - baseline)
    CTLineDraw(line, pdf)
    pdf.restoreGState()
    return width
}

func heading(_ title: String, y: CGFloat) {
    text(title, margin, y, 19, bold)
    rule(margin, y + 12, contentWidth, accent, thickness: 0.8)
}

func footer(_ pageNumber: Int) {
    rule(margin, 784, contentWidth)
    text("김보성 포트폴리오 요약", margin, 802, 10.5, regular, muted)
    text("\(pageNumber) / 3", right, 802, 10.5, semibold, muted, rightAligned: true)
}

func employer(_ company: String, _ period: String, _ role: String, _ keywords: String, y: CGFloat) {
    text(company, margin, y, 17, bold)
    text(period, right, y, 11.5, semibold, muted, rightAligned: true)
    text(role, margin, y + 22, 12.8, semibold)
    text(keywords, margin, y + 42, 12.1, regular, muted)
}

func overviewItem(_ title: String, _ outcome: String, detail: String, context: [String], column: Int) {
    let columnWidth = (contentWidth + 20) / 3
    let x = margin + CGFloat(column) * columnWidth
    let maxWidth = columnWidth - 20
    text(title, x, 281, 13.3, semibold, maxWidth: maxWidth)
    text(outcome, x, 314, 25, bold, accent, maxWidth: maxWidth)
    text(detail, x, 338, 11.5, semibold, maxWidth: maxWidth)
    for (index, line) in context.enumerated() {
        text(line, x, 355 + CGFloat(index) * 15, 11.2, regular, muted, maxWidth: maxWidth)
    }
}

func companyPage(_ title: String, _ role: String, _ period: String) {
    text(title, margin, 82, 37, bold)
    text(period, right, 80, 12.2, semibold, muted, rightAligned: true)
    text(role, margin, 112, 15.5, semibold, accent)
}

func currentProject(_ title: String, _ details: [String], _ outcome: String, _ condition: String, y: CGFloat) {
    text(title, margin, y, 16.3, bold, maxWidth: 355)
    text(outcome, right, y, 19, bold, accent, rightAligned: true, maxWidth: 137)
    text(condition, right, y + 21, 11, regular, muted, rightAligned: true, maxWidth: 170)
    for (index, line) in details.enumerated() {
        text(line, margin, y + 33 + CGFloat(index) * 19, 12.3, regular, muted)
    }
}

struct Project {
    let name: String
    let work: String
    var outcome: String = ""
    var condition: String = ""
}

func previousProjects(_ projects: [Project], y: CGFloat) {
    for (index, project) in projects.enumerated() {
        let row = y + CGFloat(index) * 67
        text(project.name, margin, row, 14.7, bold, maxWidth: 345)
        text(project.work, margin, row + 19, 11.6, regular, muted, maxWidth: 346)
        if !project.outcome.isEmpty {
            text(project.outcome, right, row, 16.9, bold, accent, rightAligned: true, maxWidth: 144)
            text(project.condition, right, row + 19, 10.8, regular, muted, rightAligned: true, maxWidth: 144)
        }
        if index + 1 < projects.count { rule(margin, row + 35, contentWidth) }
    }
}

func drawWebsiteLink(_ website: URL, modules: [[Bool]]) {
    let qrWidth: CGFloat = 67
    let qrTop: CGFloat = 137
    let qrX = right - qrWidth
    let textRight = qrX - 10

    let moduleWidth = qrWidth / CGFloat(modules.count + 8)
    let qrSquare = CGRect(x: qrX, y: pageHeight - qrTop - qrWidth, width: qrWidth, height: qrWidth)
    pdf.saveGState()
    pdf.setFillColor(color(0xffffff))
    pdf.fill(qrSquare)
    pdf.setFillColor(color(0x000000))
    for (row, line) in modules.enumerated() {
        for (column, filled) in line.enumerated() where filled {
            let x = qrX + CGFloat(column + 4) * moduleWidth
            let y = pageHeight - qrTop - CGFloat(row + 5) * moduleWidth
            pdf.addRect(CGRect(x: x, y: y, width: moduleWidth, height: moduleWidth))
        }
    }
    pdf.fillPath()
    pdf.restoreGState()
    pdf.setURL(website as CFURL, for: qrSquare)

    let websiteLabel = "포트폴리오 웹 보기"
    let websiteWidth = text(websiteLabel, textRight, 163, 11.2, semibold, accent, rightAligned: true)
    rule(textRight - websiteWidth, 166, websiteWidth, accent)
    pdf.setURL(website as CFURL,
               for: CGRect(x: textRight - websiteWidth, y: pageHeight - 170, width: websiteWidth, height: 20))
    text("QR로 열기", textRight, 181, 10, regular, muted, rightAligned: true)
}

pdf.beginPDFPage(nil)
text("김보성", margin, 81, 45, bold)
text("DX 엔지니어", margin, 115, 19, semibold, accent)

let email = "andy9608@naver.com"
let emailWidth = text(email, right, 78, 12.5, semibold, accent, rightAligned: true)
rule(right - emailWidth, 82, emailWidth, accent)
pdf.setURL(URL(string: "mailto:\(email)")! as CFURL,
           for: CGRect(x: right - emailWidth, y: pageHeight - 86, width: emailWidth, height: 24))
text("경력 2년 5개월", right, 106, 12.2, semibold, rightAligned: true)
text("2026.11 기준", right, 123, 10.8, regular, muted, rightAligned: true)

text("공정 문서 검토에 AI를 적용하고,", margin, 155, 14, maxWidth: 330)
text("검사 데이터 분석과 설비 3D 이미지 제작을 자동화했습니다.", margin, 176, 14, maxWidth: 330)

if CommandLine.arguments.count == 5 {
    let website = URL(string: CommandLine.arguments[3])!
    let matrixURL = URL(fileURLWithPath: CommandLine.arguments[4])
    let modules = try JSONDecoder().decode([[Bool]].self, from: Data(contentsOf: matrixURL))
    drawWebsiteLink(website, modules: modules)
}

heading("대표 성과", y: 235)
overviewItem("공정 감사 문서 검토", "4시간 → 5분", detail: "AI로 공정 문서 4종 대조",
             context: ["감사 1회 검토 시간"], column: 0)
overviewItem("PWM 자동화 라인 증설", "연 480만 개", detail: "추가 확보한 생산능력",
             context: ["공급 문제로 인한 월간 라인 정지", "200분 → 0분"], column: 1)
overviewItem("AI 수주 검토 도구", "상위 5%", detail: "고객 회신을 읽고 납품안 비교",
             context: ["삼일PwC 과제 참가자 2,916명 중", "개인 AX 해커톤"], column: 2)

heading("경력", y: 404)
employer("티디케이한국", "2026.07부터 재직 중", "DX 엔지니어",
         "검사 데이터 분석, 백업 자동화, SCADA 화면 갱신", y: 448)
rule(margin, 505, contentWidth)
employer("디와이오토", "2024.06 - 2026.06", "자동차 전장용 모터 생산기술 공정개발",
         "양산 라인 증설, 공정 문서 대조 자동화, 모터 검사 개선", y: 533)

let secondColumn: CGFloat = 312
text("기술", margin, 632, 19, bold)
text("학력 및 자격", secondColumn, 632, 19, bold)
rule(margin, 644, secondColumn - margin - 26, accent, thickness: 0.8)
rule(secondColumn, 644, right - secondColumn, accent, thickness: 0.8)
text("Python, pandas, Claude API", margin, 670, 12.2, maxWidth: 230)
text("SCADA, SketchUp Ruby, Blender Python", margin, 693, 12.2, maxWidth: 230)
text("Control Plan, PFMEA, 4M 변경 관리", margin, 716, 12.2, maxWidth: 230)
text("인천대학교 자동차공학 공학사", secondColumn, 670, 12.2)
text("산업안전산업기사, 프로그래밍기능사", secondColumn, 693, 12.2)
text("TOEIC 755점, OPIc IM2", secondColumn, 716, 12.2)
footer(1)
pdf.endPDFPage()

pdf.beginPDFPage(nil)
companyPage("티디케이한국", "DX 엔지니어", "2026.07부터 재직 중")
heading("검사 데이터", y: 169)
currentProject("비전 검사 불량 위치 분석", [
    "사진마다 다른 제품 위치를 같은 기준으로 보정",
    "검사 CSV와 사진을 연결해 기준 사진 한 장에 각 불량 좌표 표시",
], "월 1,200 lot", "분석 목표, 기존 월 4 lot", y: 222)
rule(margin, 295, contentWidth)
currentProject("설비 데이터 자동 백업", [
    "원본이 삭제되기 전에 검사 CSV와 사진을 자동 수집",
    "실행 및 실패 이력을 기록하고 수집 파일을 불량 분석에 연결",
], "0분", "정기 백업 수작업 시간", y: 331)

heading("설비 운영", y: 444)
currentProject("설비 3D 모델링 및 렌더링 내재화", [
    "SketchUp과 Blender로 재질 적용, 파일 변환 및 렌더링 자동화",
    "설비 48대의 3D 이미지를 제작해 SCADA 화면에 적용",
], "약 2,000만 원", "동일 작업의 외주비 절감", y: 497)
rule(margin, 570, contentWidth)
currentProject("설비 모니터링 화면 갱신", [
    "기존 2개 라인에 증설 설비 약 15대와 상태등 반영",
    "설비 48대의 IP 표준화, SCADA 전체 전환 진행 중",
], "50% → 100%", "갱신 대상 라인의 표시 범위", y: 606)
footer(2)
pdf.endPDFPage()

pdf.beginPDFPage(nil)
companyPage("디와이오토", "자동차 전장용 모터 생산기술 공정개발", "2024.06 - 2026.06")
heading("문서 자동화 및 검사 개선", y: 160)
previousProjects([
    Project(name: "공정 감사 문서 검토 자동화", work: "AI로 공정 문서 4종 대조 및 검토 보고서 자동 생성",
            outcome: "4시간 → 5분", condition: "감사 1회 검토 시간"),
    Project(name: "모터 검사 오류 원인 분석", work: "전압 강하 때 검사가 종료되는 원인을 확인하고 수정안을 협의",
            outcome: "6.5초 → 6.0초", condition: "검사 사이클 타임"),
    Project(name: "Error Proof 점검 횟수 조정", work: "26개 공정의 5년 치 불량 이력 검토, 18개 공정은 교대당 1회로 조정",
            outcome: "연 243시간", condition: "점검 시간 절감"),
    Project(name: "설비 일상점검 웹앱", work: "라인 QR, 사진 첨부 및 월간 보고서 시제품 개발",
            outcome: "30분 → 15분", condition: "점검 기록 1회, 시연 기준"),
], y: 201)

heading("양산 라인 및 원가", y: 460)
previousProjects([
    Project(name: "PWM 자동화 라인 증설", work: "공급 방식 10종 비교 및 속도 시험 15회로 양산 조건 확정",
            outcome: "월 200분 → 0분", condition: "공급 문제로 인한 라인 정지"),
    Project(name: "BLDC 모터 코일 권선 변경", work: "장력과 전기 특성을 검증하고 시험 생산을 거쳐 양산 이관",
            outcome: "연 3억 원", condition: "코일 사용량 감소에 따른 절감"),
    Project(name: "PWM 생산성 분석과 지그 교체", work: "3년 치 생산 기록으로 지그 마모 주기를 찾아 예방 교체 기준에 반영",
            outcome: "개당 120원", condition: "대상 제품 수익성 개선"),
], y: 505)

footer(3)
pdf.endPDFPage()
pdf.closePDF()

try JSONEncoder().encode(unicodeByFont).write(to: mapURL)
