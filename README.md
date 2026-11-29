# 김보성 포트폴리오

웹은 `dist/index.html`에서 엽니다. 웹 경력과 프로젝트는 `dist/about.html` 및 `dist/cases/`에서, 요약 PDF의 내용은 `scripts/portfolio-pdf.swift`에서 수정합니다.

## PDF 미리보기

산돌고딕 Neo가 있는 macOS에서 Python 3과 Swift를 사용합니다.

```sh
python3 -m venv .venv
. .venv/bin/activate
python -m pip install -r scripts/pdf-requirements.txt
python scripts/build-pdf.py
```

생성한 PDF는 `dist/포트폴리오_김보성.pdf`에서 확인할 수 있습니다. 공개 웹 주소를 입력하면 첫 장에 클릭 링크와 QR이 추가됩니다. 주소는 `--url` 옵션으로 지정합니다.

## GitHub Pages

저장소의 Settings → Pages에서 배포 소스를 **GitHub Actions**로 지정합니다. `main`에 변경사항을 올리면 워크플로가 Pages의 공개 주소로 PDF를 다시 만들고 `dist/`를 배포합니다. 첫 실행은 Actions 탭에서도 시작할 수 있습니다.
