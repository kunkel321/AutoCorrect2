#Include "%A_LineFile%\..\DpiKeepSize.ahk"   ; keeps its window its size across monitors with different scales
#SingleInstance
#Requires AutoHotkey v2+
;===============================================================================
;   Get/Set my default audio devices.  Updated: 12-30-2026
; A tool to view and change the default playback/recording devices, and to
; adjust per-device volume and mute.
; AudioTool.ahk was designed and made by Claude AI.
; Modeled on PrinterTool.ahk by Kunkel321 (with help from Garry, Boiler, RussF).
;
; Gets #Included with AutoCorrect2.ahk, but also works as a stand-alone script.
; Hotkey: AudioToolHk in the [Hotkeys] section of ..\Data\acSettings.ini.
;   Blank = no hotkey.  If the key (or the ini file) is missing, it's Shift+Alt+A.
; It is also an item in AutoCorrect2's system tray menu (AudioTool in [TrayMenu]).
;
; HOW IT WORKS -- the short version:
;   Enumerating devices uses the documented Core Audio API (IMMDeviceEnumerator).
;   SETTING the default device, however, has no public API.  Windows exposes it
;   only through the undocumented IPolicyConfig interface (CLSID
;   {870af99c-...}, method SetDefaultEndpoint).  Every audio-switching utility
;   out there uses this same trick.  It has worked since Vista and still works
;   on Win10/11, but be aware it is not officially supported by Microsoft.
;
;   Vtable indexes used below (0=QueryInterface, 1=AddRef, 2=Release, then...):
;     IMMDeviceEnumerator: 3=EnumAudioEndpoints  4=GetDefaultAudioEndpoint  5=GetDevice
;     IMMDeviceCollection: 3=GetCount  4=Item
;     IMMDevice:           3=Activate  4=OpenPropertyStore  5=GetId  6=GetState
;     IPropertyStore:      5=GetValue
;     IPolicyConfig:      13=SetDefaultEndpoint
;     IAudioEndpointVolume: 7=SetMasterVolumeLevelScalar  9=GetMasterVolumeLevelScalar
;                          14=SetMute  15=GetMute
;===============================================================================

; ============ Theme colors (same convention as PrinterTool.ahk) ==============
if FileExist("..\Data\colorThemeSettings.ini") {
	settingsFile := "..\Data\colorThemeSettings.ini"
	themeFont := IniRead(settingsFile, "ColorSettings", "fontColor", "0x1F1F1F")
	themeForm := IniRead(settingsFile, "ColorSettings", "formColor", "0xE5E4E2")
	themeList := IniRead(settingsFile, "ColorSettings", "listColor", "0xFFFFFF")
}
else ; Ini file not there, so use these colors instead.
	themeFont := "0x1F1F1F", themeForm := "0xE5E4E2", themeList := "0xFFFFFF"

; ============ Single global state bag ========================================
; Only ever READ as a variable (properties get written), so functions don't
; need `global` declarations to touch it.
AD := { gui:       ""            ; the Gui object, or "" when closed
      , lvPlay:    ""            ; playback ListView
      , lvRec:     ""            ; recording ListView
      , play:      []            ; array of device objects, index == LV row
      , rec:       []
      , volCache:  Map()         ; deviceId -> IAudioEndpointVolume wrapper
      , showAll:   false         ; include disabled/unplugged endpoints?
      , busy:      false         ; suppress slider/checkbox events while syncing
      , fontColor: themeFont
      , formColor: themeForm
      , listColor: themeList }

; ============ GUIDs / constants ==============================================
CLSID_MMDeviceEnumerator  := "{BCDE0395-E52F-467C-8E3D-C4579291692E}"
IID_IMMDeviceEnumerator   := "{A95664D2-9614-4F35-A746-DE8DB63617E6}"
CLSID_PolicyConfigClient  := "{870af99c-171d-4f9e-af0d-e63df40c2bc9}"
IID_IPolicyConfig         := "{f8679f50-850a-41cf-9c72-430f290290c8}"
IID_IAudioEndpointVolume  := "{5CDF2C82-841E-4546-9722-0CF74078229A}"
PKEY_Device_FriendlyName  := "{a45c254e-df1c-4efd-8020-67d146a850e0}"  ; PID 14

; eRender=0  eCapture=1
; DEVICE_STATE:  1=Active  2=Disabled  4=NotPresent  8=Unplugged   0xF=All
; ERole:  0=Console  1=Multimedia  2=Communications

; ============ Tray -- only when running stand-alone ==========================
; When #Included, AutoCorrect2.ahk makes the tray icon and menu.
if (A_LineFile = A_ScriptFullPath) {
	TraySetIcon("shell32.dll", 169) ; Icon of a speaker playing music
	A_TrayMenu.Insert("1&", "Audio Devices", (*) => AudioTool())
	A_TrayMenu.Insert("2&")
}

; ============ Hotkey =========================================================
AD_SetHotkey()
AD_SetHotkey()
{	hk := "+!a"                      ; Shift+Alt+A, unless the ini says otherwise.
	try hk := Trim(IniRead("..\Data\acSettings.ini", "Hotkeys", "AudioToolHk", hk))
	if (hk = "")                     ; Blank in the ini = no hotkey.
		return
	try Hotkey(hk, AudioTool)
	catch as e                       ; A typo in the ini shouldn't stop AutoCorrect2 from loading.
		TrayTip("AudioToolHk=" hk "`n" e.Message, "Audio Tool: hotkey not set", "Icon!")
}

AudioTool(*)
{	if (AD.gui) {           ; Already open -- just bring it forward and rescan.
		try {
			AD.gui.Show()
			AD_Refresh()
			return
		}
		catch
			AD.gui := ""    ; Stale handle; fall through and rebuild.
	}

	fc := "c" SubStr(AD.fontColor, -6)   ; Ensure exactly one 'c' on the left.
	lc := SubStr(AD.listColor, -6)

	g := Gui("-MinimizeBox", "Audio Device Switcher")
	AD.gui := g
	g.BackColor := AD.formColor
	g.MarginX := 12, g.MarginY := 10
	g.OnEvent("Close", AD_Close)
	g.OnEvent("Escape", AD_Close)

	g.SetFont("s12 bold " fc)
	g.Add("Text", "xm", "View or Set Default Audio Devices ...")
	g.SetFont("s9 norm " fc)
	g.Add("Text", "xm y+2", "Double-click a device to make it the default.  Right-click for more options.")

	; ---------------------------- Playback ----------------------------------
	g.SetFont("s10 bold " fc)
	g.Add("Text", "xm y+12", "Playback  (speakers, headphones)")
	g.SetFont("s10 norm " fc)
	AD.lvPlay := g.Add("ListView", "xm y+4 w518 r6 -Multi Grid NoSort NoSortHdr Background" lc
		, ["Device", "Status"])
	AD.lvPlay.OnEvent("ItemSelect",  AD_ItemSelect.Bind("play"))
	AD.lvPlay.OnEvent("DoubleClick", AD_DblClick.Bind("play"))
	AD.lvPlay.OnEvent("ContextMenu", AD_Menu.Bind("play"))

	g.SetFont("s9 norm " fc)
	g.Add("Text", "xm y+6 w32 h22 +0x200", "Vol:")   ; 0x200 = vertically center
	g.Add("Slider", "x+2 yp w280 h24 Range0-100 Page10 TickInterval25 vPlayVol", 0)
		.OnEvent("Change", AD_VolChange.Bind("play"))
	g.Add("Checkbox", "x+8 yp+4 w58 vPlayMute", "Mute")
		.OnEvent("Click", AD_MuteToggle.Bind("play"))
	g.Add("Button", "x+8 yp-5 w130 h26", "Set as Default")
		.OnEvent("Click", AD_SetDefaultBtn.Bind("play"))

	; --------------------------- Recording ----------------------------------
	g.SetFont("s10 bold " fc)
	g.Add("Text", "xm y+14", "Recording  (microphones, line-in)")
	g.SetFont("s10 norm " fc)
	AD.lvRec := g.Add("ListView", "xm y+4 w518 r6 -Multi Grid NoSort NoSortHdr Background" lc
		, ["Device", "Status"])
	AD.lvRec.OnEvent("ItemSelect",  AD_ItemSelect.Bind("rec"))
	AD.lvRec.OnEvent("DoubleClick", AD_DblClick.Bind("rec"))
	AD.lvRec.OnEvent("ContextMenu", AD_Menu.Bind("rec"))

	g.SetFont("s9 norm " fc)
	g.Add("Text", "xm y+6 w32 h22 +0x200", "Vol:")
	g.Add("Slider", "x+2 yp w280 h24 Range0-100 Page10 TickInterval25 vRecVol", 0)
		.OnEvent("Change", AD_VolChange.Bind("rec"))
	g.Add("Checkbox", "x+8 yp+4 w58 vRecMute", "Mute")
		.OnEvent("Click", AD_MuteToggle.Bind("rec"))
	g.Add("Button", "x+8 yp-5 w130 h26", "Set as Default")
		.OnEvent("Click", AD_SetDefaultBtn.Bind("rec"))

	; --------------------------- Bottom row ---------------------------------
	g.SetFont("s9 norm " fc)
	g.Add("Checkbox", "xm y+14 h26 +0x200 vShowAll", "Show disabled / unplugged")
		.OnEvent("Click", AD_ToggleShowAll)
	g.Add("Button", "x+14 yp w86 h26 Default", "Refresh").OnEvent("Click", (*) => AD_Refresh())
	g.Add("Button", "x+6 yp w110 h26", "Sound Panel").OnEvent("Click", (*) => AD_SoundPanel("play"))
	g.Add("Button", "x+6 yp w86 h26", "Close").OnEvent("Click", AD_Close)

	AD_Refresh()
	g.Show()
	DpiKeepSize.Watch(g)
}

; =============================================================================
;                              LIST POPULATION
; =============================================================================

AD_Refresh(*)
{	if !AD.gui
		return
	AD.volCache := Map()             ; Endpoints may have come or gone; start clean.
	AD.play := AD_GetDevices(0)      ; eRender
	AD.rec  := AD_GetDevices(1)      ; eCapture
	AD_FillLV(AD.lvPlay, AD.play)
	AD_FillLV(AD.lvRec,  AD.rec)
	AD_SyncVolume("play")
	AD_SyncVolume("rec")
}

; Fills a ListView.  Row number == index into the matching device array, which
; is why the LV is created with NoSort -- a header click would desync them.
AD_FillLV(lv, devs)
{	lv.Opt("-Redraw")
	lv.Delete()
	selRow := 0
	for i, d in devs {
		lv.Add(, d.name, AD_StatusText(d))
		if (d.isDefault)
			selRow := i
	}
	lv.ModifyCol(1, 370)
	lv.ModifyCol(2, 118)
	if (selRow)
		lv.Modify(selRow, "Select Focus Vis")
	else if (devs.Length)
		lv.Modify(1, "Select Focus")
	lv.Opt("+Redraw")
}

AD_StatusText(d)
{	s := ""
	if (d.isDefault)
		s := "Default"
	if (d.isComm)
		s := s ? s " + Comms" : "Comms"
	if (s = "")
		s := "--"
	switch d.state {
		case 2: s .= " (Disabled)"
		case 4: s .= " (Not present)"
		case 8: s .= " (Unplugged)"
	}
	return s
}

; Returns the device object for the focused row, or "" if nothing is selected.
AD_SelectedDev(which)
{	lv   := (which = "play") ? AD.lvPlay : AD.lvRec
	devs := (which = "play") ? AD.play   : AD.rec
	row := lv.GetNext(0, "F")        ; focused row
	if !row
		row := lv.GetNext()          ; ...else first selected row
	if (row && devs.Has(row))
		return devs[row]
	return ""
}

; =============================================================================
;                            CORE AUDIO ENUMERATION
; =============================================================================

; Returns an array of {name, id, state, isDefault, isComm} for one data flow.
;   dataFlow: 0 = eRender (playback), 1 = eCapture (recording)
AD_GetDevices(dataFlow)
{	global CLSID_MMDeviceEnumerator, IID_IMMDeviceEnumerator
	devs := []
	try
		enum := ComObject(CLSID_MMDeviceEnumerator, IID_IMMDeviceEnumerator)
	catch as e {
		MsgBox("Couldn't open the audio device enumerator.`n`n" e.Message
			, "Audio Device Switcher", "Icon!")
		return devs
	}

	; --- Which ones are currently default?  (Role 0 = Console, 2 = Comms) ---
	defId := "", commId := ""
	try {
		ComCall(4, enum, "int", dataFlow, "int", 0, "ptr*", &p := 0)   ; GetDefaultAudioEndpoint
		defId := AD_DeviceId(ComValue(13, p))
	}
	try {
		ComCall(4, enum, "int", dataFlow, "int", 2, "ptr*", &p2 := 0)
		commId := AD_DeviceId(ComValue(13, p2))
	}

	; --- Enumerate ----------------------------------------------------------
	mask := AD.showAll ? 0xF : 0x1     ; all states, or active only
	try {
		ComCall(3, enum, "int", dataFlow, "uint", mask, "ptr*", &pColl := 0)  ; EnumAudioEndpoints
		coll := ComValue(13, pColl)    ; VT_UNKNOWN -- AHK releases it for us
		ComCall(3, coll, "uint*", &count := 0)                                ; GetCount
	}
	catch as e {
		MsgBox("Couldn't enumerate audio endpoints.`n`n" e.Message
			, "Audio Device Switcher", "Icon!")
		return devs
	}

	Loop count {
		try {
			ComCall(4, coll, "uint", A_Index - 1, "ptr*", &pDev := 0)          ; Item
			dev := ComValue(13, pDev)
			id  := AD_DeviceId(dev)
			devs.Push({ name:      AD_DeviceName(dev)
			          , id:        id
			          , state:     AD_DeviceState(dev)
			          , isDefault: (id = defId)
			          , isComm:    (id = commId) })
		}
		catch
			continue   ; A flaky endpoint shouldn't kill the whole list.
	}
	return devs
}

AD_DeviceId(dev)     ; IMMDevice::GetId -- returns a CoTaskMem'd LPWSTR we must free.
{	ComCall(5, dev, "ptr*", &pId := 0)
	id := StrGet(pId, "UTF-16")
	DllCall("ole32\CoTaskMemFree", "ptr", pId)
	return id
}

AD_DeviceState(dev)  ; IMMDevice::GetState
{	ComCall(6, dev, "uint*", &st := 0)
	return st
}

; IMMDevice::OpenPropertyStore -> IPropertyStore::GetValue(PKEY_Device_FriendlyName)
AD_DeviceName(dev)
{	global PKEY_Device_FriendlyName
	ComCall(4, dev, "uint", 0, "ptr*", &pStore := 0)   ; 0 = STGM_READ
	store := ComValue(13, pStore)

	pk := Buffer(20, 0)                                ; PROPERTYKEY = GUID + DWORD pid
	DllCall("ole32\CLSIDFromString", "wstr", PKEY_Device_FriendlyName, "ptr", pk)
	NumPut("uint", 14, pk, 16)                         ; PID 14 = FriendlyName

	pv := Buffer(24, 0)                                ; PROPVARIANT (x64)
	ComCall(5, store, "ptr", pk, "ptr", pv)
	name := ""
	if (NumGet(pv, 0, "ushort") = 31)                  ; VT_LPWSTR
		name := StrGet(NumGet(pv, 8, "ptr"), "UTF-16")
	DllCall("ole32\PropVariantClear", "ptr", pv)
	return name ? name : "(unnamed device)"
}

; =============================================================================
;                          SET THE DEFAULT DEVICE
; =============================================================================

AD_SetDefaultBtn(which, *) => AD_SetDefault(which, "all")
AD_DblClick(which, Ctrl, Item, *) => (Item ? AD_SetDefault(which, "all") : 0)

;   role: "all"  = Console + Multimedia + Communications  (the usual want)
;         "comm" = Communications only  (e.g. a headset just for calls)
AD_SetDefault(which, role := "all")
{	global CLSID_PolicyConfigClient, IID_IPolicyConfig
	d := AD_SelectedDev(which)
	if !d {
		MsgBox("Select a device first.", "Audio Device Switcher", "Icon!")
		return
	}
	if (d.state != 1) {
		MsgBox("That device isn't active " AD_StatusText(d) ",`nso Windows won't accept it as the default.`n`n"
			 . "Enable it in the Sound control panel first."
			, "Audio Device Switcher", "Icon!")
		return
	}
	try {
		policy := ComObject(CLSID_PolicyConfigClient, IID_IPolicyConfig)
		if (role = "comm")
			ComCall(13, policy, "wstr", d.id, "int", 2)     ; SetDefaultEndpoint(id, eCommunications)
		else
			Loop 3                                          ; roles 0, 1, 2
				ComCall(13, policy, "wstr", d.id, "int", A_Index - 1)
	}
	catch as e {
		MsgBox("Couldn't set the default device.`n`nThis uses the undocumented IPolicyConfig "
			 . "interface, which some Windows builds restrict.`n`n" e.Message
			, "Audio Device Switcher", "Icon!")
		return
	}
	AD_Refresh()
}

; =============================================================================
;                          PER-DEVICE VOLUME / MUTE
; =============================================================================

; IMMDeviceEnumerator::GetDevice -> IMMDevice::Activate(IAudioEndpointVolume).
; Cached, because a slider drag fires Change events many times per second.
AD_EndpointVolume(id)
{	global CLSID_MMDeviceEnumerator, IID_IMMDeviceEnumerator, IID_IAudioEndpointVolume
	if AD.volCache.Has(id)
		return AD.volCache[id]

	enum := ComObject(CLSID_MMDeviceEnumerator, IID_IMMDeviceEnumerator)
	ComCall(5, enum, "wstr", id, "ptr*", &pDev := 0)      ; GetDevice
	dev := ComValue(13, pDev)

	iid := Buffer(16, 0)
	DllCall("ole32\CLSIDFromString", "wstr", IID_IAudioEndpointVolume, "ptr", iid)
	ComCall(3, dev, "ptr", iid, "uint", 23, "ptr", 0, "ptr*", &pVol := 0)  ; Activate, CLSCTX_ALL
	vol := ComValue(13, pVol)

	AD.volCache[id] := vol
	return vol
}

; Pull the current level/mute off the selected device and push it into the GUI.
AD_SyncVolume(which)
{	if !AD.gui
		return
	sl := (which = "play") ? AD.gui["PlayVol"]  : AD.gui["RecVol"]
	cb := (which = "play") ? AD.gui["PlayMute"] : AD.gui["RecMute"]
	d  := AD_SelectedDev(which)

	AD.busy := true                  ; Don't let our own writes fire Change events.
	try {
		if (!d || d.state != 1)
			throw Error("no active device")
		vol := AD_EndpointVolume(d.id)
		ComCall(9,  vol, "float*", &lvl := 0)     ; GetMasterVolumeLevelScalar (0.0 - 1.0)
		ComCall(15, vol, "int*",   &mute := 0)    ; GetMute
		sl.Enabled := true, cb.Enabled := true
		sl.Value := Round(lvl * 100)
		cb.Value := mute
	}
	catch {
		sl.Value := 0, cb.Value := 0
		sl.Enabled := false, cb.Enabled := false
	}
	finally
		AD.busy := false
}

AD_VolChange(which, Ctrl, *)
{	if AD.busy
		return
	if (d := AD_SelectedDev(which))
		try ComCall(7, AD_EndpointVolume(d.id), "float", Ctrl.Value / 100, "ptr", 0)
		catch as e
			ToolTip("Volume: " e.Message), SetTimer(() => ToolTip(), -2000)
}

AD_MuteToggle(which, Ctrl, *)
{	if AD.busy
		return
	if (d := AD_SelectedDev(which))
		try ComCall(14, AD_EndpointVolume(d.id), "int", Ctrl.Value, "ptr", 0)
		catch as e
			ToolTip("Mute: " e.Message), SetTimer(() => ToolTip(), -2000)
}

AD_ItemSelect(which, Ctrl, Item, Selected, *)
{	if (Selected)
		AD_SyncVolume(which)
}

; =============================================================================
;                            MENU / MISC HANDLERS
; =============================================================================

; Right-click on either ListView.
AD_Menu(which, Ctrl, Item, IsRightClick, X, Y)
{	d := AD_SelectedDev(which)
	m := Menu()
	m.Add("Set as default (all roles)",           (*) => AD_SetDefault(which, "all"))
	m.Add("Set as default for communications",    (*) => AD_SetDefault(which, "comm"))
	m.Add()
	m.Add("Copy device ID to clipboard",          (*) => AD_CopyId(which))
	m.Add()
	m.Add("Sound control panel (legacy mmsys)",   (*) => AD_SoundPanel(which))
	m.Add("Windows Sound settings",               (*) => Run("ms-settings:sound"))
	m.Add("App volume mixer",                     (*) => Run("ms-settings:apps-volume"))
	m.Add("Recording devices troubleshooter",     (*) => Run("ms-settings:troubleshoot"))
	m.Add()
	if (which = "play")
		m.Add("Test tone (beeps on the default)", (*) => SoundBeep(1000, 350))
	m.Add("Refresh list",                         (*) => AD_Refresh())

	if (!d)
		m.Disable("Copy device ID to clipboard"), m.Disable("Set as default (all roles)")
			, m.Disable("Set as default for communications")
	m.Show()
}

AD_CopyId(which)
{	if (d := AD_SelectedDev(which)) {
		A_Clipboard := d.id
		ToolTip("Device ID copied."), SetTimer(() => ToolTip(), -1500)
	}
}

; The old mmsys.cpl dialog.  ",,0" opens on the Playback tab, ",,1" on Recording.
AD_SoundPanel(which)
{	tab := (which = "play") ? "0" : "1"
	Run('rundll32.exe shell32.dll,Control_RunDLL mmsys.cpl,,' tab)
}

AD_ToggleShowAll(Ctrl, *)
{	AD.showAll := Ctrl.Value ? true : false
	AD_Refresh()
}

AD_Close(*)
{	if AD.gui
		try AD.gui.Destroy()
	AD.gui := "", AD.lvPlay := "", AD.lvRec := ""
	AD.play := [], AD.rec := []
	AD.volCache := Map()
}
