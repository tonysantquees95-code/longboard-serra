; Instalador do Longboard Serra para Windows (sem pedir administrador).
Unicode true
!define NOME "Longboard Serra"
!ifndef VERSAO
  !define VERSAO "1.0"
!endif
Name "${NOME}"
OutFile "LongboardSerra-Setup.exe"
InstallDir "$LOCALAPPDATA\Programs\LongboardSerra"
RequestExecutionLevel user
SetCompressor /SOLID lzma
Icon "icone.ico"
UninstallIcon "icone.ico"

Page directory
Page instfiles
UninstPage uninstConfirm
UninstPage instfiles

Section "Jogo"
  SetOutPath "$INSTDIR"
  File "LongboardSerra.exe"
  File "icone.ico"
  WriteUninstaller "$INSTDIR\Desinstalar.exe"
  CreateDirectory "$SMPROGRAMS\Vetorial Tech"
  CreateShortcut "$SMPROGRAMS\Vetorial Tech\${NOME}.lnk" "$INSTDIR\LongboardSerra.exe" "" "$INSTDIR\icone.ico"
  CreateShortcut "$DESKTOP\${NOME}.lnk" "$INSTDIR\LongboardSerra.exe" "" "$INSTDIR\icone.ico"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\LongboardSerra" "DisplayName" "${NOME}"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\LongboardSerra" "DisplayVersion" "${VERSAO}"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\LongboardSerra" "Publisher" "Vetorial Tech"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\LongboardSerra" "DisplayIcon" "$INSTDIR\icone.ico"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\LongboardSerra" "UninstallString" "$INSTDIR\Desinstalar.exe"
SectionEnd

Section "Uninstall"
  Delete "$INSTDIR\LongboardSerra.exe"
  Delete "$INSTDIR\icone.ico"
  Delete "$INSTDIR\Desinstalar.exe"
  RMDir "$INSTDIR"
  Delete "$SMPROGRAMS\Vetorial Tech\${NOME}.lnk"
  Delete "$DESKTOP\${NOME}.lnk"
  DeleteRegKey HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\LongboardSerra"
SectionEnd
