; City Land: Windows installer (built in CI with makensis on Linux).
;
;   makensis -DGAME_EXE=<path to SehirSim.exe> -DICON=<path to icon.ico>
;            -DVERSION=<short commit> -DOUT=<path of the setup exe> installer.nsi
;
; Installs for the current user only (no admin rights) into
; %LOCALAPPDATA%\CityLand, with City Land shortcuts on the desktop and in the
; Start menu and an entry in Apps / Programs with an uninstaller.
; Run with /S it installs silently and starts the game again: the game's
; own updater uses that. Saved cities live in %APPDATA%\Godot\app_userdata
; and are never touched (not by the uninstaller either).

Unicode true
SetCompressor /SOLID lzma
RequestExecutionLevel user

!define APP "City Land"
!define KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\CityLand"

Name "${APP}"
OutFile "${OUT}"
Icon "${ICON}"
UninstallIcon "${ICON}"
InstallDir "$LOCALAPPDATA\CityLand"
BrandingText "City Land ${VERSION}"
ShowInstDetails nevershow
ShowUninstDetails nevershow

!include "MUI2.nsh"
!include "FileFunc.nsh"
!define MUI_ICON "${ICON}"
!define MUI_UNICON "${ICON}"
!define MUI_FINISHPAGE_RUN "$INSTDIR\CityLand.exe"
!define MUI_FINISHPAGE_RUN_TEXT "City Land'i şimdi aç"
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "Turkish"

Section "City Land"
	SetOutPath "$INSTDIR"
	; An update replaces the running game: wait for it to close first.
	Sleep 1500
	File "/oname=CityLand.exe" "${GAME_EXE}"
	File "/oname=CityLand.ico" "${ICON}"
	WriteUninstaller "$INSTDIR\Kaldir.exe"
	CreateShortcut "$DESKTOP\City Land.lnk" "$INSTDIR\CityLand.exe" "" "$INSTDIR\CityLand.ico" 0
	CreateDirectory "$SMPROGRAMS\City Land"
	CreateShortcut "$SMPROGRAMS\City Land\City Land.lnk" "$INSTDIR\CityLand.exe" "" "$INSTDIR\CityLand.ico" 0
	CreateShortcut "$SMPROGRAMS\City Land\City Land'i kaldır.lnk" "$INSTDIR\Kaldir.exe"
	WriteRegStr HKCU "${KEY}" "DisplayName" "${APP}"
	WriteRegStr HKCU "${KEY}" "DisplayVersion" "${VERSION}"
	WriteRegStr HKCU "${KEY}" "Publisher" "hasanali6"
	WriteRegStr HKCU "${KEY}" "DisplayIcon" "$INSTDIR\CityLand.ico"
	WriteRegStr HKCU "${KEY}" "InstallLocation" "$INSTDIR"
	WriteRegStr HKCU "${KEY}" "UninstallString" '"$INSTDIR\Kaldir.exe"'
	WriteRegStr HKCU "${KEY}" "QuietUninstallString" '"$INSTDIR\Kaldir.exe" /S'
	WriteRegDWORD HKCU "${KEY}" "NoModify" 1
	WriteRegDWORD HKCU "${KEY}" "NoRepair" 1
	${GetSize} "$INSTDIR" "/S=0K" $0 $1 $2
	WriteRegDWORD HKCU "${KEY}" "EstimatedSize" $0
	; Silent install = an update from inside the game: open it again.
	IfSilent 0 +2
		Exec '"$INSTDIR\CityLand.exe"'
SectionEnd

Section "Uninstall"
	Delete "$DESKTOP\City Land.lnk"
	Delete "$SMPROGRAMS\City Land\City Land.lnk"
	Delete "$SMPROGRAMS\City Land\City Land'i kaldır.lnk"
	RMDir "$SMPROGRAMS\City Land"
	Delete "$INSTDIR\CityLand.exe"
	Delete "$INSTDIR\CityLand.ico"
	Delete "$INSTDIR\Kaldir.exe"
	RMDir "$INSTDIR"
	DeleteRegKey HKCU "${KEY}"
SectionEnd
