; Oyenza Studio installer (NSIS 3). Per-user install, no admin rights needed.
;
; The name shown to people is "Oyenza Studio" (the 0.1.x versions from 0.1.2 on said "Oyen Poni"); the install folder,
; the uninstall key, the Run value and poni.exe keep the name "Poni", so older installs upgrade in place.
;
; Build (Linux/macOS/Windows with makensis):
;   makensis -DEXE=/abs/path/poni.exe -DOUTDIR=/abs/path/dist installer/poni.nsi
; tools/package.sh does this for you.

; Native 64-bit installer (Poni itself is x64-only).
Target amd64-unicode
SetCompressor /SOLID lzma

!define APPNAME "Rustza"
!define VERSION "0.2.33"
!define PUBLISHER "nesia26 / Rustza Contributors"
!define UNINST_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\Rustza"
!define RUN_KEY "Software\Microsoft\Windows\CurrentVersion\Run"

!ifndef EXE
  !error "Pass -DEXE=<path to rustza.exe>"
!endif
!ifndef OUTDIR
  !define OUTDIR "."
!endif

Name "${APPNAME}"
OutFile "${OUTDIR}/Rustza-Setup-${VERSION}.exe"
RequestExecutionLevel user
InstallDir "$LOCALAPPDATA\Programs\Rustza"
InstallDirRegKey HKCU "Software\Rustza" "InstallDir"
BrandingText "${APPNAME} ${VERSION} (GPL-3.0)"

VIProductVersion "0.2.33.0"
VIAddVersionKey "ProductName" "${APPNAME}"
VIAddVersionKey "CompanyName" "${PUBLISHER}"
VIAddVersionKey "FileDescription" "Rustza installer"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "ProductVersion" "${VERSION}"
VIAddVersionKey "LegalCopyright" "GPL-3.0-or-later (based on Oyenza Studio, MIT Copyright (C) 2026 Jatevo Labs)"

!include "MUI2.nsh"
!include "LogicLib.nsh"
!include "WinMessages.nsh"
!include "FileFunc.nsh"
!include "Sections.nsh"

; Ask a running Poni to quit (it saves its data on WM_CLOSE), wait up to 3 s,
; then force-close with the fully qualified system taskkill.
!macro StopPoni
  FindWindow $0 "Rustza.Island"
  ${If} $0 <> 0
    SendMessage $0 ${WM_CLOSE} 0 0 /TIMEOUT=2000
    StrCpy $1 0
    ${DoWhile} $0 <> 0
      ${If} $1 >= 30
        ${Break}
      ${EndIf}
      Sleep 100
      FindWindow $0 "Rustza.Island"
      IntOp $1 $1 + 1
    ${Loop}
  ${EndIf}
  nsExec::Exec '"$SYSDIR\taskkill.exe" /IM rustza.exe /F'
  Sleep 200
!macroend
!define MUI_ICON "../crates/poni/res/poni.ico"
!define MUI_UNICON "../crates/poni/res/poni.ico"
; Oyen hanging from the island on the welcome and finish pages, Poni's logo in the header (tools/make_brand.py).
!define MUI_WELCOMEFINISHPAGE_BITMAP "art/nsis-welcome.bmp"
!define MUI_HEADERIMAGE
!define MUI_HEADERIMAGE_RIGHT
!define MUI_HEADERIMAGE_BITMAP "art/nsis-header.bmp"
!define MUI_ABORTWARNING
!define MUI_COMPONENTSPAGE_SMALLDESC
!define MUI_FINISHPAGE_RUN "$INSTDIR\rustza.exe"
!define MUI_FINISHPAGE_RUN_TEXT "Launch Rustza now"
!define MUI_WELCOMEPAGE_TITLE "Welcome to Rustza"
!define MUI_WELCOMEPAGE_TEXT "Rustza puts a living notch at the top of your screen: music with synced lyrics, your day, a focus timer, AI usage, downloader, tasks and more.$\r$\n$\r$\nLicensed under GNU GPL v3.0. Installs per-user without admin rights."

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_COMPONENTS
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"

Section "Rustza" SecMain
  SectionIn RO
  ; Close a running copy so the exe can be replaced.
  !insertmacro StopPoni
  SetOutPath "$INSTDIR"
  File "/oname=rustza.exe" "${EXE}"
  File "../THIRD-PARTY-NOTICES.txt"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  Delete "$SMPROGRAMS\Poni.lnk"
  Delete "$SMPROGRAMS\Oyen Poni.lnk"
  Delete "$SMPROGRAMS\Oyenza Studio.lnk"
  CreateShortcut "$SMPROGRAMS\${APPNAME}.lnk" "$INSTDIR\rustza.exe" "" "$INSTDIR\rustza.exe" 0
  WriteRegStr HKCU "Software\Rustza" "InstallDir" "$INSTDIR"
  WriteRegStr HKCU "${UNINST_KEY}" "DisplayName" "${APPNAME}"
  WriteRegStr HKCU "${UNINST_KEY}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKCU "${UNINST_KEY}" "Publisher" "${PUBLISHER}"
  WriteRegStr HKCU "${UNINST_KEY}" "DisplayIcon" "$INSTDIR\rustza.exe"
  WriteRegStr HKCU "${UNINST_KEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${UNINST_KEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
  WriteRegStr HKCU "${UNINST_KEY}" "QuietUninstallString" '"$INSTDIR\Uninstall.exe" /S'
  WriteRegDWORD HKCU "${UNINST_KEY}" "NoModify" 1
  WriteRegDWORD HKCU "${UNINST_KEY}" "NoRepair" 1
  WriteRegDWORD HKCU "${UNINST_KEY}" "EstimatedSize" 7680
SectionEnd

Section "Start Rustza with Windows" SecAutostart
  WriteRegStr HKCU "${RUN_KEY}" "Rustza" '"$INSTDIR\rustza.exe"'
SectionEnd

; The app's own update runs this Setup silently: `/S /reopen` (crates/poni/src/services/update.rs).
Function .onInit
  ; Silent: Start with Windows stays as the person set it (the Run value already points here).
  ${If} ${Silent}
    !insertmacro UnselectSection ${SecAutostart}
  ${EndIf}
FunctionEnd

Function .onInstSuccess
  ; The finish page's "Launch Oyenza Studio now" never shows in silent mode: /reopen starts it.
  ${If} ${Silent}
    ${GetParameters} $R0
    ClearErrors
    ${GetOptions} $R0 "/reopen" $R1
    ${IfNot} ${Errors}
      Exec '"$INSTDIR\rustza.exe"'
    ${EndIf}
  ${EndIf}
FunctionEnd

!insertmacro MUI_FUNCTION_DESCRIPTION_BEGIN
  !insertmacro MUI_DESCRIPTION_TEXT ${SecMain} "The Rustza app and a Start Menu shortcut."
  !insertmacro MUI_DESCRIPTION_TEXT ${SecAutostart} "Open Rustza automatically when you sign in. You can change this later from its menu."
!insertmacro MUI_FUNCTION_DESCRIPTION_END

Section "Uninstall"
  !insertmacro StopPoni
  Delete "$INSTDIR\rustza.exe"
  Delete "$INSTDIR\THIRD-PARTY-NOTICES.txt"
  Delete "$INSTDIR\Uninstall.exe"
  RMDir "$INSTDIR"
  Delete "$SMPROGRAMS\${APPNAME}.lnk"
  Delete "$SMPROGRAMS\Poni.lnk"
  Delete "$SMPROGRAMS\Oyen Poni.lnk"
  DeleteRegValue HKCU "${RUN_KEY}" "Rustza"
  DeleteRegKey HKCU "${UNINST_KEY}"
  DeleteRegKey HKCU "Software\Rustza"
  RMDir /r "$LOCALAPPDATA\Rustza"
SectionEnd
