#SingleInstance Force
#Requires AutoHotkey v2.0
SetWorkingDir(A_ScriptDir)

; ========================================
; This is AutoCorrect2, with HotstringHelper2
; A comprehensive tool for creating, managing, and analyzing hotstrings
; Version: 12-30-2026 
; Author: kunkel321
; AI Used: Claude
; Inspired by: AutoCorrect.ahk (Jim Biancolo) https://www.biancolo.com/blog/autocorrect/
; Thread on AutoHotkey forums: https://www.autohotkey.com/boards/viewtopic.php?f=83&t=120220
; Project location on GitHub: https://github.com/kunkel321/AutoCorrect2 
; New versions will be on GitHub.  See also 'Tools\Updater.exe' for updates. 
; ========================================

; ============== OPTIONAL INCLUDES ==============
; These files need to be in the same directory or properly referenced
; The "*i" prevents an error if the file doesn't exist.
#Include "*i ..\Includes\DateTool.ahk"              ;  Calendar tool with holidays -- Optional
#Include "*i ..\Includes\PrinterTool.ahk"           ;  Shows list of installed printers -- Optional 
#Include "*i ..\Includes\AudioTool.ahk"             ;  View/set default audio devices, volume, mute -- Optional
#Include "*i ..\Includes\ChatGptWordLookup.ahk"     ;  ChatGPT-based word definitions -- Optional
#Include "*i ..\Includes\NonWordList.ahk"           ;  Flag non-words for removal from the Exam Pane word list -- Optional

#HotIf Config.EnableHotStrQuickLookup ;  So users can permanently disable HQL via acSettings.ini
    #Include "*i ..\Includes\HotstringQuickLookup.ahk"  ;  Get usage stats for selected hotstring --Optional
#HotIf Config.EnableDragTools ;  So users can permanently disable DragTools via acSettings.ini
    #Include "*i ..\Includes\DragTools.ahk" ;  Mouse right-click/drags trigger things   -- Optional 
#HotIf Config.EnableMoveResizeTools ; So users can permanently disable Move and Resize Tools via acSettings.ini
    #Include "*i ..\Includes\MoveResizeTools.ahk" ;  Alt+Ctrl left/right mouse drag on Window   -- Optional 
#HotIf 
; There are required includes defined below the class Config code.

;=============== PERSONAL ITEMS =================
; If user has custom hotstrings, they can optionally keep them in a "PersonalHotstrings.ahk" file.
#Include "*i PersonalHotstrings.ahk" ;  -- Optional*
; *Note:  If the ini key, SeparateLibForBoilerplates=1, then this file is mandatory.  It will be created if not found. 

; =============== CONFIGURATION ===============
; The configuration is now centralized in acSettings.ini
; This class handles loading, validating, and providing defaults for all settings
class Config {
    ; ===== File Paths (Constants) =====
    static SettingsFile := "..\Data\acSettings.ini"
    
    ; ===== Constants =====
    static ScriptName := "AutoCorrect2.ahk"
    static HHWindowTitle := A_UserName "'s Hotstring Helper"
    static ValidOkMessage := "-no problems found" 
    static PilcrowSymbol := "¶" ; Keep symbols defined here because the 
    static DotSymbol := "• " ; Unicode characters don't get saved by
    static TabSymbol := "⟹ " ; the ini file correctly.
    
    ; ===== Settings Properties (Loaded from INI) =====
    ; NOTE: AHK v2 requires static properties to have an initial value.
    ; These defaults are used if the INI file doesn't exist or is incomplete.
    ; During normal operation, LoadSettings() overwrites these with INI values.
    ; This serves as both a language requirement AND a fallback safety mechanism.
    
    ; General Configuration
    static HotstringLibrary := "AutoCorrectHotstrings.ahk"
    static BoilerplateHotstringLibrary := "PersonalHotstrings.ahk"
    static NewTemporaryHotstrLib := "AutoCorrectHotstrings (1).ahk"
    static DiacriticHotstringLibrary := "..\Includes\DiacriticHotstrings.ahk" ; Fixed: must match the #Include path below
    static RemovedHsFile := "..\Data\RemovedHotstrings.txt" ; At iniRead, gets replaced with 'RemovedHotstrings.txt'.
    static AutoCorrectsLogFile := "..\Data\AutoCorrectsLog.txt"
    static ACLogContinuousFile := "..\Data\ACLogContinuous.txt"
    static ErrContextLog := "..\Data\ErrContextLog.txt"
    static ACLogAnalyzer := "..\Tools\ACLogAnalyzer.exe"
    static SettingsManager := "..\Tools\SettingsManager.exe"
    static FileManager := ""
    static ControlButtonCfg := Map()  ; Populated by LoadSettings() from [ControlButtons] ini section.
    static CODE_ERROR_LOG := 0
    static CODE_DEBUG_LOG := 0
    
    ; HotstringHelper Dual Library Support
    static SeparateLibForBoilerplates := 0
    static BeepOnStartup := 1
    static BeepOnFunctionCheck := 1
    
    ; Hotkeys
    static HotstringHelperActivationHotkey := "#h"
    static AutoCorrect2EditThisScriptHk := "^+e"
    static LastTriggerHk := "!F3"
    static StringReportHk := "^F3"
    static SystemUpTimeHk := "!+u"
    static ACLogAnalyzerHk := "!^+q"

    ; Includes
    static EnableHotStrQuickLookup := 1
    static EnableDragTools := 1
    static EnableMoveResizeTools := 1
    static EnableDiacriticHotstrings := 1   ; 0 = turn off every item in Includes\DiacriticHotstrings.ahk

    ; UI Settings
    static DefaultFontSize := "s11" ; At iniRead, gets replaced with '11'.
    static LargeFontSize := "s15"
    static DefaultWidth := 366
    static HeightSizeIncrease := 300
    static ExamPaneListHeight := 200
    static WidthSizeIncrease := 400
    static InitialFocusTarget := "auto"

    ; BoilerPlate Options
    static DefaultBoilerPlateOpts := ""
    static BoilerplatePrefix := ";"
    static BoilerplateSuffix := ""
    static FirstLettersToInclude := 5
    static MinWordLength := 2
    static MaxClipLength := 0                ; Clipboard longer than this opens a blank form (0 = no limit)
    static RememberWindowPosition := 1       ; Reopen HH where it was last dragged to (else centered)
    static BeepOnAppend := 1                 ; Beep once a new rule is live (Reload paths beep via BeepOnStartup)
    static SpellCheckReplacement := 1        ; Windows spell check in HH's Replacement box (see SpellMark)
    static SpellCheckSquiggles := 1          ; 1 = red squiggles under just the misspelled words; 0 = whole box turns red
    static EmptyFormDefaults := 0            ; Empty clipboard: AC defaults (opts, Function, Log, AC) instead of a bare form
    static DarkModeButtons := 1              ; darkButtons in colorThemeSettings.ini (ColorThemeIntegrator's "Dark buttons" box)
    
    ; AutoCorrect Options
    static DefaultAutoCorrectOpts := "B0X"
    static MakeAcFuncByDefault := 1
    static MakeBpFuncByDefault := 1
    static AcLogByDefault := 1               ; new AC entries: pre-tick Log   (only when Function is ticked)
    static AcPasteByDefault := 0             ; new AC entries: pre-tick Paste (only when Function is ticked)
    static BpLogByDefault := 0               ; same two for new boilerplate entries
    static BpPasteByDefault := 0
    static AutoCommentWithFreqAndStats := 1
    static AutoEnterNewEntry := 1
    static AutoOpenExamPane := 1
    static AutoBigReplBox := 1
    static AutoBigLineLimit := 5
    static AutoBigCharLimit := 40
    
    ; Word Lists
    static WordListFile := "..\Data\ExamPaneWordList253k.txt"
    static FrequencyListFile := "..\Data\unigram_freq_list_filtered_102k.csv"
    
    ; Editor
    static DefaultEditor := "Notepad.exe"
    static EditorPath := ""
    ; EditorCmd is a full command-line template with {file} and {line} placeholders.
    ; When present, it is the preferred way to open a file AT a specific line, e.g.
    ;    "C:\Users\bob\AppData\Local\Programs\Microsoft VS Code\Code.exe" -r -g "{file}:{line}"
    ; Left blank, the code falls back to launching EditorPath then sending Ctrl+G.
    static EditorCmd := ""
    
    ; Appearance (Colors)
    static FormColor := "0xE5E4E2" ; Overwritten if ColorThemeSettings.ini is present.
    static FontColor := "c0x1F1F1F" ; Overwritten if ColorThemeSettings.ini is present.
    static ListColor := "0xFFFFFF" ; Overwritten if ColorThemeSettings.ini is present.
    static Brightness := 128
    static LightGreen := "b8f3ab"
    static DarkGreen := "0d3803"
    static LightRed := "fd7c73"
    static DarkRed := "B90012"
    static ValidityDialogGreen := ""
    static ValidityDialogRed := ""
    
    ; AutoCorrect System Settings
    static EnableLogging := 1
    static BeepOnAutoCorrection := 1
    static BackspaceWindow := 1000
    static CapFixTwoLetterWords := 1
    static PrecedingWordCount := 6
    static FollowingWordCount := 4
    static FollowingWordTimeout := 8
    static AppSkiplist := []
    static WinSkiplist := []
    static AutoCorrectionsEnabled := true
    static BeepOnContextLog := 1
    static BeepOnCapFix := 1
    static CapFixTimeoutMs := 300       ; How long the caps fix waits for the 3rd letter
    static CapFixTwoLetterList := "OF,TO,IN,IT,IS,AS,AT,WE,HE,BY,ON,BE,NO" ; Words CapFixTwoLetterWords fixes (upstream's hard-coded list)
    static LogActiveExe := 0            ; Append [process.exe] to each AutoCorrectsLog line
    static LogExtendedDetail := 1       ; Append time and "typed -> result" to each log line
    static LogCapFixes := 1             ; Log the double-capital fixes (THe -> The) too
    static LogRuleLocation := 1         ; Add the rule's library and line (BP:311) to each log line
    static SuppressAfterBackspace := 1  ; Backspacing a correction mutes that rule briefly
    static SuppressSeconds := 5         ; ...for this long, measured from the Backspace
    static TrayMenuCfg := Map()         ; Populated by LoadSettings() from [TrayMenu]: item key -> shown (true/false)


    ; ============================================================
    ; ===== INITIALIZATION =====
    ; ============================================================
    
    static Init() {
        ; Ensure settings file exists, creating defaults if needed
        this.EnsureSettingsFileExists()
        
        ; Load all settings from ini file
        this.LoadSettings()
        
        ; Load color theme settings (kept separate for UI isolation)
        this.LoadThemeColors()
        
        ; Perform any necessary calculations and validations
        this.CalculateBrightness()
        this.ValidityDialogGreen := this.Brightness < 128 ? "c" Config.LightGreen : "c" Config.DarkGreen 
        this.ValidityDialogRed := this.Brightness < 128 ? "c" Config.LightRed  : "c" Config.DarkRed
        
        ; Try to find VSCode if available
        this.EditorPath := "C:\Users\" A_UserName "\AppData\Local\Programs\Microsoft VS Code\Code.exe"
        if !FileExist(this.EditorPath)
            this.EditorPath := this.DefaultEditor

        ; If no EditorCmd was supplied in the ini, synthesize one when the editor is
        ; a known "go to line" capable editor. This gives goto-line behavior out of
        ; the box; an explicit [Shared] EditorCmd= key always wins over this.
        if (this.EditorCmd = "") {
            SplitPath(this.EditorPath, &editorExe)
            switch StrLower(editorExe) {
                case "code.exe", "code - insiders.exe", "codium.exe", "cursor.exe":
                    this.EditorCmd := '"' this.EditorPath '" -r -g "{file}:{line}"'
                case "notepad++.exe":
                    this.EditorCmd := '"' this.EditorPath '" -n{line} "{file}"'
                case "sublime_text.exe":
                    this.EditorCmd := '"' this.EditorPath '" "{file}:{line}"'
            }
        }
        Debug("EditorCmd in use: " (this.EditorCmd = "" ? "(none -- legacy Ctrl+G path)" : this.EditorCmd))
    }
    
    static EnsureSettingsFileExists() {
        if !FileExist(this.SettingsFile) {
            ; First run (or the ini was deleted): start from the neutral defaults that ship with
            ; AutoCorrect2.  The Updater keeps acSettings.ini up to date from the same file.
            defaultsFile := "..\Data\acSettings.default.ini"
            if FileExist(defaultsFile) {
                try {
                    FileCopy(defaultsFile, this.SettingsFile)
                    return
                }
            }
            acMsgBox.show("The settings file was not found at:`n"
                . this.SettingsFile 
                . "`nDefault values will be used."
                . "`n`nYou might need to get the INI file from the github.com/kunkel321/autocorrect2 repo."
                ,, 4160 " icon!")
        }
    }
    
    ; ============================================================
    ; ===== SETTINGS LOADING =====
    ; ============================================================
    
    static LoadSettings() {
        if !FileExist(this.SettingsFile)
            return
        
        ; [Files] Section
        ; NOTE: The INI stores bare filenames; the "..\Data\" or "..\Tools\" prefix is
        ; added in code below. Fallback defaults here must therefore also be bare
        ; filenames — not full relative paths — or we'd double the prefix when the
        ; INI key is missing (e.g. "..\Data\..\Data\RemovedHotstrings.txt").
        this.HotstringLibrary           := this.ReadIni("Files", "HotstringLibrary", "AutoCorrectHotstrings.ahk")
        this.NewTemporaryHotstrLib      := this.ReadIni("Files", "NewTemporaryHotstrLib", "AutoCorrectHotstrings (1).ahk")
        this.BoilerplateHotstringLibrary := this.ReadIni("Files", "BoilerplateHotstringLibrary", "PersonalHotstrings.ahk")
        this.RemovedHsFile              := "..\Data\" this.ReadIni("Files", "RemovedHsFile", "RemovedHotstrings.txt")
        this.AutoCorrectsLogFile        := "..\Data\" this.ReadIni("Files", "AutoCorrectsLogFile", "AutoCorrectsLog.txt")
        this.ACLogContinuousFile        := "..\Data\" this.ReadIni("Files", "ACLogContinuousFile", "ACLogContinuous.txt")
        this.ErrContextLog              := "..\Data\" this.ReadIni("Files", "ErrContextLog", "ErrContextLog.txt")
        this.WordListFile               := "..\Data\" this.ReadIni("Files", "WordListFile", "ExamPaneWordList253k.txt")
        this.FrequencyListFile          := "..\Data\" this.ReadIni("Files", "FrequencyListFile", "unigram_freq_list_filtered_102k.csv")
        this.ACLogAnalyzer              := "..\Tools\" this.ReadIni("Files", "ACLogAnalyzer", "ACLogAnalyzer.exe")
        this.SettingsManager            := "..\Tools\" this.ReadIni("Files", "SettingsManager", "SettingsManager.exe")
        this.FileManager                := this.ReadIni("Files", "FileManagerPath", "")

        ; [Shared] Section
        ; Editor
        this.DefaultEditor              := this.ReadIni("Shared", "DefaultEditor", "Notepad.exe")
        ; Command-line template for "open file AT line". Same key/format that
        ; ScriptAuditor.ahk uses. The ini value is wrapped in an extra pair of
        ; outer quotes because GetPrivateProfileString strips them, e.g.
        ;   EditorCmd=""C:\...\Code.exe" -r -g "{file}:{line}""
        this.EditorCmd                  := this.ReadIni("Shared", "EditorCmd", "")
        ; Safety net: if the outer wrapping quotes were left off in the ini, Windows
        ; strips the quotes around the exe path instead, leaving an unbalanced string
        ; like:  C:\...\Code.exe" -r -g "{file}:{line}
        ; That shape (no leading quote, no trailing quote, but quotes inside) is only
        ; ever the result of that mistake, so put the stripped pair back.
        if (this.EditorCmd != "" && SubStr(this.EditorCmd, 1, 1) != '"' &&
            SubStr(this.EditorCmd, -1) != '"' && InStr(this.EditorCmd, '"'))
            this.EditorCmd := '"' this.EditorCmd '"'
        ; Green and Red
        this.LightGreen                 := this.ReadIni("Shared", "LightGreen", "b8f3ab")
        this.DarkGreen                  := this.ReadIni("Shared", "DarkGreen", "0d3803")
        this.LightRed                   := this.ReadIni("Shared", "LightRed", "fd7c73")
        this.DarkRed                    := this.ReadIni("Shared", "DarkRed", "B90012")

        ; [Hotkeys] Section
        this.HotstringHelperActivationHotkey := this.ReadIni("Hotkeys", "HotstringHelperActivationHotkey", "#h")
        this.AutoCorrect2EditThisScriptHk := this.ReadIni("Hotkeys", "AutoCorrect2EditThisScriptHk", "^+e")
        this.LastTriggerHk := this.ReadIni("Hotkeys", "LastTriggerHk", "!F3")
        this.StringReportHk := this.ReadIni("Hotkeys", "StringReportHk", "^F3")
        this.SystemUpTimeHk := this.ReadIni("Hotkeys", "SystemUpTimeHk", "!+u")
        this.ACLogAnalyzerHk := this.ReadIni("Hotkeys", "ACLogAnalyzerHk", "#+q")
        
        ; [HotstringHelper] Section   
        ; General
        this.CODE_DEBUG_LOG             := this.ReadIni("HotstringHelper", "CODE_DEBUG_LOG", 0)
        this.CODE_ERROR_LOG             := this.ReadIni("HotstringHelper", "CODE_ERROR_LOG", 0)
        ; Dual Library Support
        this.SeparateLibForBoilerplates := this.ReadIni("HotstringHelper", "SeparateLibForBoilerplates", 0)
        this.EnableHotStrQuickLookup    := this.ReadIni("HotstringHelper", "EnableHotStrQuickLookup", 1)
        this.EnableDragTools            := this.ReadIni("HotstringHelper", "EnableDragTools", 1)
        this.EnableMoveResizeTools      := this.ReadIni("HotstringHelper", "EnableMoveResizeTools", 1)
        this.EnableDiacriticHotstrings  := this.ReadIni("HotstringHelper", "EnableDiacriticHotstrings", 1)
        this.BeepOnStartup              := this.ReadIni("HotstringHelper", "BeepOnStartup", 1)
        this.BeepOnFunctionCheck        := this.ReadIni("HotstringHelper", "BeepOnFunctionCheck", 1)
        ; UI
        this.DefaultFontSize            := "s" this.ReadIni("HotstringHelper", "DefaultFontSize", "11")
        this.LargeFontSize              := "s" this.ReadIni("HotstringHelper", "LargeFontSize", "15")
        this.DefaultWidth               := this.ReadIni("HotstringHelper", "DefaultWidth", 366)
        this.HeightSizeIncrease         := this.ReadIni("HotstringHelper", "HeightSizeIncrease", 300)
        this.ExamPaneListHeight         := this.ReadIni("HotstringHelper", "ExamPaneListHeight", 200)
        this.WidthSizeIncrease          := this.ReadIni("HotstringHelper", "WidthSizeIncrease", 400)
        this.InitialFocusTarget         := this.ReadIni("HotstringHelper", "InitialFocusTarget", "auto")
        ; BoilerPlate
        this.DefaultBoilerPlateOpts     := this.ReadIni("HotstringHelper", "DefaultBoilerPlateOpts", "")
        this.BoilerplatePrefix          := this.ReadIni("HotstringHelper", "BoilerplatePrefix", ";")
        this.BoilerplateSuffix          := this.ReadIni("HotstringHelper", "BoilerplateSuffix", "")
        this.FirstLettersToInclude      := this.ReadIni("HotstringHelper", "FirstLettersToInclude", 5)
        this.MinWordLength              := this.ReadIni("HotstringHelper", "MinWordLength", 2)
        this.MaxClipLength              := this.ReadIni("HotstringHelper", "MaxClipLength", 0)
        this.RememberWindowPosition     := this.ReadIni("HotstringHelper", "RememberWindowPosition", 1)
        this.BeepOnAppend               := this.ReadIni("HotstringHelper", "BeepOnAppend", 1)
        this.SpellCheckReplacement      := this.ReadIni("HotstringHelper", "SpellCheckReplacement", 1)
        this.SpellCheckSquiggles        := this.ReadIni("HotstringHelper", "SpellCheckSquiggles", 1)
        this.EmptyFormDefaults          := this.ReadIni("HotstringHelper", "EmptyFormDefaults", 0)
        ; AutoCorrect
        this.DefaultAutoCorrectOpts     := this.ReadIni("HotstringHelper", "DefaultAutoCorrectOpts", "B0X")
        this.MakeAcFuncByDefault        := this.ReadIni("HotstringHelper", "MakeAcFuncByDefault", 1)
        this.MakeBpFuncByDefault        := this.ReadIni("HotstringHelper", "MakeBpFuncByDefault", 1)
        this.AcLogByDefault             := this.ReadIni("HotstringHelper", "AcLogByDefault", 1)
        this.AcPasteByDefault           := this.ReadIni("HotstringHelper", "AcPasteByDefault", 0)
        this.BpLogByDefault             := this.ReadIni("HotstringHelper", "BpLogByDefault", 0)
        this.BpPasteByDefault           := this.ReadIni("HotstringHelper", "BpPasteByDefault", 0)
        this.AutoCommentWithFreqAndStats := this.ReadIni("HotstringHelper", "AutoCommentWithFreqAndStats", 1)
        this.AutoEnterNewEntry          := this.ReadIni("HotstringHelper", "AutoEnterNewEntry", 1)
        this.AutoOpenExamPane           := this.ReadIni("HotstringHelper", "AutoOpenExamPane", 1)
        this.AutoBigReplBox             := this.ReadIni("HotstringHelper", "AutoBigReplBox", 1)
        this.AutoBigLineLimit           := this.ReadIni("HotstringHelper", "AutoBigLineLimit", 5)
        this.AutoBigCharLimit           := this.ReadIni("HotstringHelper", "AutoBigCharLimit", 40)

        ; [ACSystem] Section
        ; AutoCorrectSystem
        this.EnableLogging              := this.ReadIni("ACSystem", "EnableLogging", 1)
        this.BeepOnAutoCorrection       := this.ReadIni("ACSystem", "BeepOnCorrection", 1)
        this.BackspaceWindow            := this.ReadIni("ACSystem", "BackspaceWindow", 1000)
        this.BeepOnContextLog           := this.ReadIni("ACSystem", "BeepOnContextLog", 1)
        this.PrecedingWordCount         := this.ReadIni("ACSystem", "PrecedingWordCount", 6)
        this.FollowingWordCount         := this.ReadIni("ACSystem", "FollowingWordCount", 4)
        this.FollowingWordTimeout       := this.ReadIni("ACSystem", "FollowingWordTimeout", 8)
        ; Skiplist (Apps and Windows)
        SkiplistString                  := this.ReadIni("ACSystem", "AppSkiplist", "")
        this.AppSkiplist                := StrSplit(SkiplistString, ",")
        WinSkiplistString               := this.ReadIni("ACSystem", "WinSkiplist", "")
        this.WinSkiplist                := StrSplit(WinSkiplistString, ",")
        this.BeepOnCapFix               := this.ReadIni("ACSystem", "BeepOnCapFix", 1)
        this.CapFixTwoLetterWords       := this.ReadIni("ACSystem", "CapFixTwoLetterWords", 1)
        this.CapFixTimeoutMs            := this.ReadIni("ACSystem", "CapFixTimeoutMs", 300)
        this.CapFixTwoLetterList        := this.ReadIni("ACSystem", "CapFixTwoLetterList", "OF,TO,IN,IT,IS,AS,AT,WE,HE,BY,ON,BE,NO")
        this.LogActiveExe               := this.ReadIni("ACSystem", "LogActiveExe", 0)
        this.LogExtendedDetail          := this.ReadIni("ACSystem", "LogExtendedDetail", 1)
        this.LogCapFixes                := this.ReadIni("ACSystem", "LogCapFixes", 1)
        this.LogRuleLocation            := this.ReadIni("ACSystem", "LogRuleLocation", 1)
        this.SuppressAfterBackspace     := this.ReadIni("ACSystem", "SuppressAfterBackspace", 1)
        this.SuppressSeconds            := this.ReadIni("ACSystem", "SuppressSeconds", 5)

        ; [TrayMenu] Section
        ; ItemKey=1 shows a system tray menu item, ItemKey=0 hides it.  A missing key means shown,
        ; so an older ini never loses menu items.  See SetupTrayMenu() for the keys.
        this.TrayMenuCfg := Map()
        this.TrayMenuCfg.CaseSense := false
        trayText := ""
        try trayText := IniRead(this.SettingsFile, "TrayMenu")
        for line in StrSplit(trayText, "`n", "`r")
            if RegExMatch(line, "^([^=;][^=]*)=(.*)$", &m)
                this.TrayMenuCfg[Trim(m[1])] := (Trim(m[2]) != "0")

        ; [ControlButtons] Section
        ; Read entire section in one call; parse into a Map of {show, close} objects.
        ; Format per key:  ButtonName=1,close  or  ButtonName=0,stay  (second token optional).
        ; If section or key is absent the button defaults to shown/stay (forward-compatible).
        this.ControlButtonCfg := Map()
        sectionText := ""
        try sectionText := IniRead(this.SettingsFile, "ControlButtons")
        for line in StrSplit(sectionText, "`n", "`r") {
            if !RegExMatch(line, "^([^=;][^=]*)=(.*)$", &m)
                continue
            name  := Trim(m[1])
            parts := StrSplit(m[2], ",")
            show  := (Trim(parts[1]) = "1")
            doClose := (parts.Length > 1 && Trim(parts[2]) ~= "i)^close$")
            this.ControlButtonCfg[name] := {show: show, close: doClose}
        }
    }

    ; True unless [TrayMenu] hides the item (ItemKey=0).
    static ShowTrayItem(key) => !this.TrayMenuCfg.Has(key) || this.TrayMenuCfg[key]

    ; ============================================================
    ; ===== THEME COLORS (kept separate from app settings) =====
    ; ============================================================
    
    static LoadThemeColors() {
        if FileExist("..\Data\colorThemeSettings.ini") {
            ctSettingsFile := "..\Data\colorThemeSettings.ini"
            ; --- Get current colors from ini file. 
            this.FontColor := "c" IniRead(ctSettingsFile, "ColorSettings", "fontColor")
            this.ListColor := IniRead(ctSettingsFile, "ColorSettings", "listColor")
            this.FormColor := IniRead(ctSettingsFile, "ColorSettings", "formColor")
            this.DarkModeButtons := IniRead(ctSettingsFile, "ColorSettings", "darkButtons", 1) ; older theme files lack it
        }
        ; If theme file doesn't exist, defaults are already set in static declarations
    }

    ; ============================================================
    ; ===== HELPER METHODS =====
    ; ============================================================
    
    ; Generic ini reader with fallback defaults and type conversion
    static ReadIni(section, key, default := "") {
        if !FileExist(this.SettingsFile)
            return default
        
        ; Use a unique sentinel value to distinguish between "key not found" and "key is empty"
        ; This allows optional hotkeys to be saved as blank values
        sentinel := "<<<KEY_NOT_FOUND>>>"
        value := IniRead(this.SettingsFile, section, key, sentinel)
        
        ; Only return default if key was not found in INI file
        if (value = sentinel)
            return default
        
        ; If default is numeric (Integer or Float), convert the read value to integer
        if (Type(default) = "Integer" or Type(default) = "Float") {
            return Integer(value)
        }
        
        ; Return the actual value (even if it's empty string, which allows optional hotkeys)
        return value
    }
    
    ; Library file for a validation source tag: "AC", "BP" or "DI".
    static LibraryForSource(source) {
        switch source {
            case "BP": return this.BoilerplateHotstringLibrary
            case "DI": return this.DiacriticHotstringLibrary
            default:   return this.HotstringLibrary
        }
    }

    ; Diacritic items are scanned during validation only when they are actually loaded.
    static DiacriticsActive() => (this.EnableDiacriticHotstrings && FileExist(this.DiacriticHotstringLibrary))

    ; More than one library is scanned, so conflict tags need an AC/BP/DI prefix.
    ; With only the main library, tags stay in the original "[line 489]" form.
    static MultiLibActive() => (this.SeparateLibForBoilerplates = 1 || this.DiacriticsActive())

    ; Calculate brightness from form color
    static CalculateBrightness() {
        formColor := this.FormColor
        
        ; Convert hex string to number if needed
        if Type(formColor) = "String" && InStr(formColor, "0x") {
            formColor := Integer("0x" SubStr(formColor, 3))
        }
        
        if formColor is Number {
            r := (formColor >> 16) & 0xFF
            g := (formColor >> 8) & 0xFF
            b := formColor & 0xFF
            this.Brightness := (r * 299 + g * 587 + b * 114) / 1000
        }
        
        return this.Brightness
    }
}

; Check if a Skiplisted app is currently the active (focused) window
AutoCorrectionsActivelyRunning() {
    ; Check if skiplisted app is focused
    if IsSkiplistedFocused()
        return false
    ; Check if user has manually disabled autocorrections
    if !Config.AutoCorrectionsEnabled
        return false
    ; Autocorrections are active
    return true
}

IsSkiplistedFocused() {
    ; Check app skiplist (by process name).  ActiveExeName() returns "" instead
    ; of throwing when there is no resolvable active window -- this runs inside
    ; #HotIf evaluation, so an uncaught throw here is an error dialog mid-typing.
    activeProcessName := ActiveExeName()
    for processName in Config.AppSkiplist {
        if (processName != "" && activeProcessName = processName)
            return true
    }
    
    ; Check window skiplist (by window title, partial match).  Not WinActive():
    ; it uses the default SetTitleMatchMode 1 (starts-with), so "Hotstring Helper"
    ; never matched HH's real title, "<user>'s Hotstring Helper".
    activeTitle := ""
    try activeTitle := WinGetTitle("A")
    for windowTitle in Config.WinSkiplist {
        if (windowTitle != "" && InStr(activeTitle, windowTitle))
            return true
    }
    
    return false
}


; ============== REQUIRED INCLUDES ==============
; These files need to be in the same directory or properly referenced
#Include "..\Includes\AutoCorrectSystem.ahk"  ;  Autocorrection module -- REQUIRED

#HotIf AutoCorrectionsActivelyRunning() ; Only if no Skiplisted apps are active and autocorrections are enabled.
    #Include "AutoCorrectHotstrings.ahk"       ;  Library of hotstrings -- REQUIRED
#HotIf

; Words with diacritics (:B0X:Bjorn::f("Bjørn") etc.).  Included AFTER the main library
; so the main library's items take precedence.  Same skiplist / tray-toggle rules, plus its own on/off
; switch: EnableDiacriticHotstrings in [HotstringHelper].  The extra "&& ..." also makes
; this a different #HotIf from the one above, so a trigger that is in both files is a
; second variant (the main library's wins), not a "duplicate hotstring" load error.
#HotIf AutoCorrectionsActivelyRunning() && Config.EnableDiacriticHotstrings
    #Include "*i ..\Includes\DiacriticHotstrings.ahk"  ;  Diacritic corrections -- Optional
#HotIf

#Include "..\Includes\AcMsgBox.ahk" ; For custom msgbox system. -- REQUIRED
#Include "..\Includes\DpiKeepSize.ahk" ; Keeps windows their size across monitors with different scales. -- REQUIRED
#Include "..\Includes\HotstringConflicts.ahk" ; Conflict engine shared with ConflictingStringLocator (used by Check/Append). -- REQUIRED

; Initialize configuration
Config.Init()
Debug("======[SCRIPT START]======")

; =============== TRAY MENU SETUP ===============
SetupTrayMenu() {
    acMenu := A_TrayMenu
    acMenu.Delete
    acMenu.SetColor("Silver")
    
    trayLabel := Config.ScriptName (A_IsAdmin ? " (admin)" : "")  ; Same convention as HotkeyHub and ScreenSnip.
    acMenu.Add(trayLabel, (*) => Utils.CheckClipboard()) ; Opens hh2 gui.
    acMenu.SetIcon(trayLabel, "..\Resources\Icons\AhkBluePsicon.ico")
    acMenu.Default := trayLabel
    
    ; Every item below can be hidden in the [TrayMenu] section of acSettings.ini (ItemKey=0).
    ; The top item (opens Hotstring Helper) and "Exit Script" are always shown.
    AddItem("EditThisScript", "Edit This Script", (*) => EditThisScript(), "edit-Blue.ico")
    AddItem("HotstringLibrary", "Hotstring Library", (*) => OpenHotstringLibrary(), "library-Blue.ico")
    AddItem("AutoCorrectLog", "Open AutoCorrect Log", (*) => Utils.OpenFileAtEnd(Config.AutoCorrectsLogFile), "log-Blue.ico")
    AddItem("ResetHHWindowPosition", "Reset HH Window Position", (*) => WindowPos.Reset(), "repeat-Blue.ico") ; Forgets the saved spot; next open is centered.
    AddItem("SettingsManager", "Open Settings Manager", (*) => Run(Config.SettingsManager), "settings-Blue.ico")
    AddItem("SettingsDashboard", "Open Settings Dashboard", (*) => OpenSettingsDashboard(), "settingsDash-Blue.ico")
    if FileExist("..\Tools\Updater.exe")
        AddItem("CheckForUpdates", "Check for Updates", (*) => Run("..\Tools\Updater.exe"), "update-Blue.ico")
    AddItem("RestartScript", "Restart Script", (*) => Reload(), "repeat-Blue.ico")
    AddItem("OpenFolder", "Open AutoCorrect2 Folder", (*) => OpenAC2Folder(), "open-file-Blue.ico")
    AddItem("GitHub", "Go to GitHub Repository", (*) => Run("https://github.com/kunkel321/AutoCorrect2"), "github-Blue.ico")
    ; Handy, but not autocorrect-related.
    AddItem("PrinterTool", "Run Printer Tool", (*) => RunPrinterTool(), "printer-Blue.ico")
    AddItem("AudioTool", "Run Audio Tool", (*) => RunAudioTool(), "audio-Blue.ico")
    AddItem("Calendar", "Show Calendar", (*) => RunDateTool(), "calendar-Blue.ico")
    AddItem("SystemUpTime", "System Up Time", (*) => UpTime(), "clock-Blue.ico")
    AddItem("ListLinesDebug", "List Lines Debug", (*) => ListLines(), "ListLines-Blue.ico")

    if AddItem("EnableAutoCorrections", "Enable AutoCorrections", (*) => ToggleAutoCorrections())
        && Config.AutoCorrectionsEnabled
        acMenu.Check("Enable AutoCorrections")

    acMenu.Add("Exit Script", (*) => ExitApp())  ; Always shown.
    acMenu.SetIcon("Exit Script", "..\Resources\Icons\exit-Blue.ico")

    ; "Start with Windows" goes at the bottom.
    if AddItem("StartWithWindows", "Start with Windows", (*) => StartUpAC())
        && FileExist(A_Startup "\" Config.ScriptName ".lnk")
        acMenu.Check("Start with Windows")

    ; Adds a tray menu item unless [TrayMenu] hides it.  Returns true if the item was added.
    AddItem(key, label, action, icon := "") {
        if !Config.ShowTrayItem(key)
            return false
        acMenu.Add(label, action)
        if icon != ""
            try acMenu.SetIcon(label, "..\Resources\Icons\" icon)
        return true
    }

    ; Opens the AutoCorrect2 folder in the file manager from acSettings.ini (or Explorer).
    OpenAC2Folder(*) {
        SplitPath(A_ScriptDir,, &parentDir)
        fm := (Config.FileManager = "" || !FileExist(Config.FileManager)) ? "explorer.exe" : Config.FileManager
        Run('"' fm '" "' parentDir '"')
    }
    ; This function is only accessed via the systray menu item.  It toggles adding/removing
    ; link to this script in Windows Start up folder.  Applies custom icon too.
    StartUpAC(*) {	
        if FileExist(A_Startup "\" Config.ScriptName ".lnk") {
            FileDelete(A_Startup "\" Config.ScriptName ".lnk")
            acMsgBox.show("" Config.ScriptName " will NO LONGER auto`nstart with Windows.",, "icon!")
        } Else {
            ; Target whichever interpreter is running us now (the renamed
            ; Core\AutoCorrect2.exe, or an installed AutoHotkey64.exe) and pass the
            ; script explicitly, so the shortcut works however the user launched it.
            FileCreateShortcut(A_AhkPath, A_Startup "\" Config.ScriptName ".lnk"
            , A_WorkingDir, '"' A_ScriptFullPath '"', "", A_ScriptDir "\..\Resources\Icons\AhkBluePsicon.ico")
            ; Windows' "Startup apps" toggle remembers a disabled entry by name.
            ; Re-creating the .lnk doesn't clear that, so the new shortcut can sit
            ; there silently disabled.  A 12-byte value starting 02 marks it enabled.
            enabled := Buffer(12, 0), NumPut("UChar", 2, enabled)
            try RegWrite(enabled, "REG_BINARY"
                , "HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder"
                , Config.ScriptName ".lnk")
            acMsgBox.show(Config.ScriptName " will now auto`nstart with Windows.",, "icon!")
        }
        Reload()
    }

    ; This function toggles AutoCorrections on/off via systray menu
    ToggleAutoCorrections(*) {
        Config.AutoCorrectionsEnabled := !Config.AutoCorrectionsEnabled
        acMenu := A_TrayMenu
        if Config.AutoCorrectionsEnabled {
            try acMenu.Check("Enable AutoCorrections")     ; the item may be hidden in [TrayMenu]
            acMsgBox.show("AutoCorrections are now ENABLED", , "icon!")
        } else {
            try acMenu.Uncheck("Enable AutoCorrections")
            acMsgBox.show("AutoCorrections are now DISABLED", , "icon!")
        }
    }
}

If (Config.AutoCorrect2EditThisScriptHk != "") {
    Hotkey(Config.AutoCorrect2EditThisScriptHk,EditThisScript)
}
EditThisScript(*) {	; Open AutoCorrect2 script in VSCode
	if !Utils.OpenFileAtLine(Config.ScriptName)
		acMsgBox.show 'cannot run ' Config.ScriptName
}

; Helper for control panel button actions. Using Func.Bind() passes 'action' and
; 'doClose' by value at creation time, avoiding the AHK v2 closure-by-reference
; problem that would otherwise cause all buttons to call the last iteration's action.
_ControlBtnAction(action, doClose, *) {
    action.Call()
    if doClose
        UI.MainForm.Hide()
}

; Used by the tray menu and the Control Panel.  Shows a placeholder until the app exists.
OpenSettingsDashboard(*) {
    if FileExist("..\Tools\SettingsDashboard.exe")
        Run("..\Tools\SettingsDashboard.exe")
    else
        acMsgBox.show("The Settings Dashboard is under construction.`n`nFor now, please use the Settings Manager.",, "icon!")
}

OpenHotstringLibrary(*) {
    if !Utils.OpenFileAtEnd(Config.HotstringLibrary) ; HH appends new rules at the bottom
        acMsgBox.show 'cannot run ' Config.EditorPath ' or cannot run ' Config.HotstringLibrary
}

; These tools are optional #Includes, so their functions might not exist.  IsSet() prevents an error
; if they don't.  Calling them directly means the menu items work whatever their hotkeys are, even blank.
RunPrinterTool(*) {
    if IsSet(PrinterTool)
        PrinterTool()
    else
        acMsgBox.show("Includes\PrinterTool.ahk isn't loaded.",, "icon!")
}
RunAudioTool(*) {
    if IsSet(AudioTool)
        AudioTool()
    else
        acMsgBox.show("Includes\AudioTool.ahk isn't loaded.",, "icon!")
}
; DateTool sets its hotkey in its own code (monthCalHotkey), so this one sends the hotkey.
RunDateTool(*) {
    Send "!+d"
}

If (Config.SystemUpTimeHk != "")
    Hotkey(Config.SystemUpTimeHk, UpTime)
UpTime(*) { ; Uptime -- time since Windows restart
	; Get uptime using math
	ms := A_TickCount // 1000  ; Convert to seconds
	d := ms // 86400
	h := Mod(ms // 3600, 24)
	m := Mod(ms // 60, 60)
	s := Mod(ms, 60)
	
	uptime := RTrim((d ? d . " day" . (d = 1 ? "" : "s") . ", " : "")
	                . (h ? h . " hour" . (h = 1 ? "" : "s") . ", " : "")
	                . (m ? m . " minute" . (m = 1 ? "" : "s") . ", " : "")
	                . (s ? s . " second" . (s = 1 ? "" : "s") : ""), ", ")
	
	; Check for pending updates
	hasPendingUpdates := false
	try {
		RegRead("HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update", "RebootRequired")
		hasPendingUpdates := true
	} catch {
	}
	
	; Build message
	messageText := "Uptime:`n" . uptime
	if (hasPendingUpdates) {
		messageText .= "`n`n⚠ Windows updates are pending"
	}
	
	buttons := ["OK", "Restart", "Cancel"]
	
	; Show dialog
	result := acMsgBox.Show(messageText, "System Uptime", {icon: "iconi", buttons: buttons})
	
	if (result == "Restart") {
        result := acMsgBox.Show("Really Restart Computer?", "Confirmation", {icon: "icon!", buttons: ["Confirm", "Cancel"]})
		if (result == "Confirm") 
            Shutdown(2)
	}
}

; Initialize tray menu
SetupTrayMenu()

; Startup announcement
if Config.BeepOnStartup {
    SoundBeep(900, 200)
    SoundBeep(1100, 150)
}

; Initialize BackspaceContextLogger after startup is complete
SetTimer(() => BackspaceContextLogger.Start(), 1000)  ; Start after 1 second delay


; Main application loop
; The script continues running, processing hotstrings and handling events

; Note: Your hotstrings are defined in AutoCorrectHotstrings.ahk and call the f() function
; from AutoCorrectSystem.ahk when triggered.
; Example hotstring:
; :B0X:teh::f("the") 

; =============== GLOBAL VARIABLES ===============
; These variables track state throughout the application

class State {
    ; UI State
    static ExamPaneOpen := 0
    static ControlPaneOpen := 0
    static OptionsPaneOpen := 0
    static SideCPOpen := 0        ; Control Panel copy under the Options Reference pane
    static FormBig := 0
    static SymbolsVisible := 0
    static CurrentEdit := 0
    
    ; History for undo
    static TriggerHistory := []
    static ReplacementHistory := []
    
    ; Original values for restoration
    static OrigTrigger := ""
    static OrigReplacement := ""
    static TrigNeedle_Orig := ""
    
    ; Statistics
    static TriggerMatches := 0
    static ReplacementMatches := 0
    
    ; Clipboard state
    static ClipboardOld := ""
    
    ; Target window for auto-entry
    static TargetWindow := 0
    static OrigTriggerTypo := ""
    
    ; Type of content detected
    static IsBoilerplate := 0
    
    ; Library selection override (empty=auto, "AC"=AutoCorrect, "BP"=Boilerplate)
    static LibrarySelection := ""
    
    ; Dictionary initialized state
    static DictInitialized := 0
    
    ; DeltaString coloring state (NEW)
    static DeltaTrimLeft := 0
    static DeltaTrimRight := 0
    static DeltaTrimHistory := []      ; Array of {left: n, right: n}
    static OrigDeltaString := ""       ; The original full deltastring text
    
    ; Reset state to defaults
    static Reset() {
        this.ExamPaneOpen := 0
        this.ControlPaneOpen := 0
        this.FormBig := 0
        this.SymbolsVisible := 0
        
        this.TriggerHistory := []
        this.ReplacementHistory := []
        
        this.OrigTrigger := ""
        this.OrigReplacement := ""
        this.TrigNeedle_Orig := ""
        
        this.TriggerMatches := 0
        this.ReplacementMatches := 0
        
        this.IsBoilerplate := 0
        
        ; Reset library selection override
        this.LibrarySelection := ""
        
        ; Reset DeltaString coloring state (NEW)
        this.DeltaTrimLeft := 0
        this.DeltaTrimRight := 0
        this.DeltaTrimHistory := []
        this.OrigDeltaString := ""
    }
}

; =============== UI COMPONENT CREATION ===============

class UI {
    static MainForm := 0
    static Controls := Map()
    ; Control Panel buttons added by optional #Include modules (e.g. NonWordList.ahk).
    ; Same fields as the built-in entries in _CreateControlPane(), plus an optional
    ; 'help' string for F1.  Modules push here at #Include time, before UI.Init().
    static ExtraControlButtons := []
    static ListBackground := ""
    static DeltaColor := ""
    static CommentColor := ""

    ; Initialize and build the main UI
    static Init() {
        ; Create main GUI
        this.MainForm := Gui("", Config.HHWindowTitle)
        this.MainForm.Opt("-MinimizeBox +AlwaysOnTop")
        
        try this.MainForm.BackColor := Config.FormColor
        
        ; Set font settings
        fontColor := Config.FontColor != "" ? "c" SubStr(Config.FontColor, -6) : ""
        this.MainForm.SetFont(Config.DefaultFontSize " " fontColor)
        
        ; Set background color for edit controls - defined once for the whole class
        this.ListBackground := Config.ListColor != "" ? "Background" Config.ListColor : ""
        
        ; Build UI sections
        this._CreateTriggerSection()
        this._CreateReplacementSection()
        this._CreateLibrarySelectionSection()
        this._CreateCommentSection()
        this._CreateButtonSection()
        this._CreateExamPane()
        this._CreateControlPane()
        
        ; Set up event handlers
        this._SetupEventHandlers()
        
        this._CreateOptionsPane()
        this._ApplyDarkButtons()

        ; Hide panes by default
        UIActions.ShowHideExamPane(false)
        UIActions.ShowHideControlPane(false)
        UIActions.ShowHideOptionsPane(false)

        ; Remember the window position when the user finishes dragging it.
        OnMessage(0x0232, WindowPos.Save.Bind(WindowPos)) ; WM_EXITSIZEMOVE
        ; Keep HH its own size when it is dragged to a monitor with a different scale
        ; (Includes\DpiKeepSize.ahk).
        DpiKeepSize.Watch(this.MainForm)
    }

    ; Create the trigger string section
    static _CreateTriggerSection() {
        ; The "Options" caption is a button: it labels the Options box below it AND
        ; opens/closes the Options Reference pane (it replaced the old » button).
        ; Same x and width as the Options box, so it reads as that box's header.
        this.Controls["FuncHelperButton"] := this.MainForm.AddButton("xm+1 y2 w70 h21", "Options")
        ; 18 = the gap between the Options box and the Trigger box below, so this label
        ; sits over the Trigger box's left edge.
        this.Controls["TriggerLabel"] := this.MainForm.AddText("x+18 y4 w250", "Trigger String")
        
        ; Set background color for edit controls
        this.ListBackground := Config.ListColor != "" ? "Background" Config.ListColor : ""
        
        ; Add the option and trigger input fields
        this.Controls["OptionsEdit"] := this.MainForm.AddEdit(this.ListBackground " y24 xm+1 w70 h24") ; xm+1: left edge level with the Replacement box
        this.Controls["TriggerEdit"] := this.MainForm.AddEdit(this.ListBackground " x+18 w" Config.DefaultWidth - 90) ; -90 not -91: right edge at DefaultWidth+14, level with the Replacement box

        ; Add the help button
        this.Controls["HelpButton"] := this.MainForm.AddButton("x" (Config.DefaultWidth - 10) " y2 w25 h20", "?")
        this.Controls["HelpButton"].OnEvent("Click", (*) => HelpSystem.ShowHelp(true))
    }
    
	; Create the replacement string section
	static _CreateReplacementSection() {
		this.MainForm.AddText("xm", "Replacement")
		
		; Set smaller font for the toggle buttons
		this.MainForm.SetFont("s9")
		
		; Add size toggle and symbols toggle buttons
		this.Controls["SizeToggle"] := this.MainForm.AddButton("x+34 yp-5 h8", "Make Bigger") ; x+34 puts the » button's right edge level with the ? button
		this.Controls["SymbolToggle"] := this.MainForm.AddButton("x+5 h8", "Show Symbols")
		this.Controls["WrapToggle"] := this.MainForm.AddButton("x+5 h8", "Unwrap")
		; (The » button that opened the Options Reference pane is gone: the "Options" button above the Options box does that job now.)
		
		; Reset font size
		this.MainForm.SetFont(Config.DefaultFontSize)
		
		; Set background color for edit controls (copied from _CreateTriggerSection)
		this.ListBackground := Config.ListColor != "" ? "Background" Config.ListColor : ""
		
		; Add the replacement edit control
		this.Controls["ReplacementEdit"] := this.MainForm.AddEdit(this.ListBackground " +Wrap y+1 xs+1 h100 w" Config.DefaultWidth - 1) ; xs+1 / -1: left edge level with the buttons below, right edge unchanged
	}
		
	; Create the library selection section (radio buttons for AC/BP)
	static _CreateLibrarySelectionSection() {
		; Only create radio buttons if dual library support is enabled
		if Config.SeparateLibForBoilerplates {
			; AC radio button - starts at left margin, below replacement box
			this.Controls["ACRadio"] := this.MainForm.AddRadio("xm y190 h14", "AC")
			; BP radio button - positioned below AC radio button
			this.Controls["BPRadio"] := this.MainForm.AddRadio("xm y212 h14", "BP")
		}
	}
		
	; Create the comment section
	static _CreateCommentSection() {
		
		; Set background color for edit controls (same as in other sections)
		this.ListBackground := Config.ListColor != "" ? "Background" Config.ListColor : ""
        CommentColor := Config.Brightness < 128 ? "00ff22" : "005a17" 
		
		; Hard-code comment label and editbox position since we now have radio buttons above
		; This prevents AHK from auto-positioning it relative to radio buttons
		; Hard-code Y position to ensure alignment
		if Config.SeparateLibForBoilerplates {
			; If radio buttons are visible, comment box position and width adjusted
            this.Controls["CommentLabel"] := this.MainForm.AddText("x60 y182", "Comment")
            this.Controls["FunctionCheck"] := this.MainForm.AddCheckbox("x178 y182", "Function")
            this.Controls["LogCheck"]      := this.MainForm.AddCheckbox("x+8 y182",  "Log")
            this.Controls["PasteCheck"]    := this.MainForm.AddCheckbox("x+8 y182",  "Paste")
			this.Controls["CommentEdit"] := this.MainForm.AddEdit(this.ListBackground " c" CommentColor " x60 y200 w320")
		} else {
            this.Controls["CommentLabel"] := this.MainForm.AddText("xm y182", "Comment")
            this.Controls["FunctionCheck"] := this.MainForm.AddCheckbox("x178 y182", "Function")
            this.Controls["LogCheck"]      := this.MainForm.AddCheckbox("x+8 y182",  "Log")
            this.Controls["PasteCheck"]    := this.MainForm.AddCheckbox("x+8 y182",  "Paste")
			; Standard position when radio buttons are hidden
			this.Controls["CommentEdit"] := this.MainForm.AddEdit(this.ListBackground " c" CommentColor " xs y200 w" Config.DefaultWidth)
		}
	}
    
    ; Create the action buttons
    static _CreateButtonSection() {
        buttonWidth := (Config.DefaultWidth / 6) - 4
        
        this.Controls["AppendButton"] := this.MainForm.AddButton("xm y234 w" buttonWidth, "Append")
        this.Controls["CheckButton"] := this.MainForm.AddButton("x+5 y234 w" buttonWidth, "Chec&k")
        this.Controls["ExamButton"] := this.MainForm.AddButton("x+5 y234 w" buttonWidth, "E&xam")
        this.Controls["SpellButton"] := this.MainForm.AddButton("x+5 y234 w" buttonWidth, "Spell")
        this.Controls["LookButton"] := this.MainForm.AddButton("x+5 y234 w" buttonWidth, "Look")
        this.Controls["CancelButton"] := this.MainForm.AddButton("x+5 y234 w" buttonWidth, "Cancel")
    }
    
    ; Create the examination pane (initially hidden)
    static _CreateExamPane() {
        Debug("In UI class, at top of _CreateExamPane()")
        ; Set font for delta string display
        this.MainForm.SetFont("s10")
        
        ; Add left/right trim buttons and delta string
        ; All controls (trim buttons and deltastring) use y281 for horizontal alignment
        this.Controls["LeftTrimButton"] := this.MainForm.AddButton("xm y277 h50 w" (Config.DefaultWidth / 8), ">>")
        
        this.MainForm.SetFont("s14")
        fontSize := 14  ; Define fontSize for DeltaString monospaced controls
        deltaColor := Config.brightness < 128 ? "00FFFF" : "191970" 
        ; Create three overlapping monospaced-font Text controls for DeltaString coloring effect (MODIFIED)
        deltaStringWidth := Config.DefaultWidth * 3 / 4
        deltaStringX := (Config.DefaultWidth / 8) + 15  ; Position after LeftTrimButton with margin
        
        ; Blue layer (background - full original string)
        this.Controls["DeltaStringBlue"] := this.MainForm.AddText(
            "center c" deltaColor " x" deltaStringX " y279 w" deltaStringWidth, "")
        this.Controls["DeltaStringBlue"].SetFont("s" fontSize, "Consolas")
        
        ; Red left layer (trimmed-left chars in red, rest spaces - transparent background)
        this.Controls["DeltaStringRedLeft"] := this.MainForm.AddText(
            "center cRed x" deltaStringX " y279 w" deltaStringWidth " +BackgroundTrans", "")
        this.Controls["DeltaStringRedLeft"].SetFont("s" fontSize, "Consolas")
        
        ; Red right layer (spaces then trimmed-right chars in red - transparent background)
        this.Controls["DeltaStringRedRight"] := this.MainForm.AddText(
            "center cRed x" deltaStringX " y279 w" deltaStringWidth " +BackgroundTrans", "")
        this.Controls["DeltaStringRedRight"].SetFont("s" fontSize, "Consolas")
        
        ; All three layers respond to clicks (for UpdateDeltaString functionality)
        this.Controls["DeltaStringBlue"].OnEvent("Click", (*) => UIActions.UpdateDeltaString())
        this.Controls["DeltaStringRedLeft"].OnEvent("Click", (*) => UIActions.UpdateDeltaString())
        this.Controls["DeltaStringRedRight"].OnEvent("Click", (*) => UIActions.UpdateDeltaString())
        
        this.MainForm.SetFont("s10")
        this.Controls["RightTrimButton"] := this.MainForm.AddButton("x+1 y277 h50 w" (Config.DefaultWidth / 8), "<<")
        
        ; Add radio buttons for match type
        this.MainForm.SetFont(Config.DefaultFontSize)
        this.Controls["BeginningRadio"] := this.MainForm.AddRadio("y+-18 x" (Config.DefaultWidth / 6) + 7, "&Beginnings")
        this.Controls["MiddleRadio"] := this.MainForm.AddRadio("x+5", "&Middles")
        this.Controls["EndingRadio"] := this.MainForm.AddRadio("x+5", "&Endings")
        
        ; Add undo button
        this.Controls["UndoButton"] := this.MainForm.AddButton("xm y+3 h26 w" Config.DefaultWidth, "Undo (+Reset)")
        this.Controls["UndoButton"].Enabled := false
        
        ; Add match list labels and edit boxes
        this.Controls["TriggerFreqLabel"] := this.MainForm.AddText("center y+4 h25 xm w" Config.DefaultWidth / 2, "Web Freq [0]")
        this.Controls["ReplacementFreqLabel"] := this.MainForm.AddText("center h25 x+5 w" Config.DefaultWidth / 2, "Web Freq [0]")
        this.Controls["TriggerMatchLabel"] := this.MainForm.AddText("center y+-2 h25 xm w" Config.DefaultWidth / 2, "Misspells [0]")
        this.Controls["ReplacementMatchLabel"] := this.MainForm.AddText("center h25 x+5 w" Config.DefaultWidth / 2, "Fixes [0]")
        
        this.Controls["TriggerMatchesEdit"] := this.MainForm.AddEdit(this.listBackground " y+0 xm h" Config.ExamPaneListHeight " w" Config.DefaultWidth / 2)
        this.Controls["ReplacementMatchesEdit"] := this.MainForm.AddEdit(this.listBackground " x+5 h" Config.ExamPaneListHeight " w" Config.DefaultWidth / 2)
    }
        
    ; Right-side "Options Reference" pane: one button per option combination.
    ; Clicking a button fills the Options box and sets the f() checkbox; hovering
    ; explains the option with examples.  Toggled by the » button beside Unwrap.
    static _CreateOptionsPane() {
        local panelX := Config.DefaultWidth + 28
        local panelW := 200   ; wide enough for the radio captions in the form's own font
        this.Controls["OptionsPaneControls"] := []

        this.MainForm.SetFont("s9 bold")
        ctrl := this.MainForm.AddText("x" panelX " y2 w" panelW " center", "Options Reference")
        this.Controls["OptionsPaneControls"].Push(ctrl)

        ; Radio captions use the form's own font -- the same as the Exam pane's
        ; Beginnings/Middles/Endings radios -- instead of the old 9pt Courier New.
        ; SetFont() with no parameters resets the typeface too.
        this.MainForm.SetFont()
        this.MainForm.SetFont(Config.DefaultFontSize (Config.FontColor != "" ? " c" SubStr(Config.FontColor, -6) : ""))
        optionsList := [
            ["Plain",  "no function",    false,
                "Plain, no function`nNo function -- AHK handles replacement natively.`nNo logging, no beep.`nAHK auto-conforms case (teh->the, Teh->The).`nFires only on whole words -- needs space or punctuation after.`n`nExample:`n  ::maek::make`n  maek -> make"],
            ["B0X",    "Whole words",    true,
                "B0X - Whole words`nStandard f() correction. Fires only on whole words.`nDoes NOT handle suffixes.`n`nExample:`n  :B0X:maek::f('make')`n  maek -> make"],
            ["B0X?",   "Matches *word",  true,
                "B0X? - Matches *word`nFires when trigger appears at the END of a typed word.`nThe ? allows letters BEFORE the trigger -- not after.`n`nExamples:`n  :B0X?:maek::f('make')`n  maek -> make`n  remaek -> remake"],
            ["B0X*",   "Matches  word*", true,
                "B0X* - Matches word*`nFires before you have ended a word.`nWill match suffixes.`n`nExamples:`n  :B0X*:maek::f('make')`n  maek -> make`n  maeks -> makes"],
            ["B0X*?",  "Matches *word*", true,
                "B0X*? - Matches *word*`nFires immediately when trigger is typed AND allows`nletters both before and after.`n`nExamples:`n  :B0X*?:valit::f('valid')`n  valit -> valid`n  valitated -> validated`n  invalit -> invalid`n  revalitated -> revalidated"],
            ["B0XC",   "Case S.  Word",  true,
                "B0XC - Matches case sensitive Word`nCase-sensitive -- trigger must match exactly as typed.`n`nExamples:`n  :B0XC:Valit::f('Valid')`n  Valit -> Valid`t-- valit is NOT corrected"],
            ["B0X?C",  "Case S. *Word",  true,
                "B0X?C - Matches case sensitive *Word`nFires at word endings AND is case-sensitive.`n`nExamples:`n  :B0X?C:Valit::f('Valid')`n  Valit -> Valid`t`t-- valit is NOT corrected`n  InValit -> InValid`t-- Invalit is NOT corrected"],
            ["B0X*C",  "Case S.  Word*", true,
                "B0X*C - Matches case sensitive Word*`nFires immediately (no end char) AND is case-sensitive.`nHandles suffixes while only matching exact case.`n`nExamples:`n  :B0X*C:Valit::f('Valid')`n  Valit -> Valid`t`t-- valit is NOT corrected`n  Valitate -> Validate`t-- valitate is NOT corrected"],
            ["B0X*?C", "Case S. *Word*", true,
                "B0X*?C - Matches case sensitive *Word*`nFires anywhere, immediately, AND is case-sensitive.`nMost permissive case-sensitive option.`nUse with caution -- fires inside any word containing the trigger.`n`nExamples:`n  :B0X*?C:Valit::f('Valid')`n  Valit -> Valid`t`t`t-- valit is NOT corrected`n  InValit -> InValid`t`t-- Invalit is NOT corrected`n  InValited -> InValided`t-- Invalited is NOT corrected"]
        ]
        ; One radio per combination.  They are a single group (the first follows a Text
        ; control; the Control Panel button after them is not a radio), so ticking one
        ; unticks the rest.  OptionsRadios maps the combination's key (see
        ; UIActions.OptionsKey) to its radio, so UIActions.SyncOptionsUI() can tick
        ; whichever one matches the Options box.
        this.Controls["OptionsRadios"] := Map()
        this.Controls["OptionsRadioActions"] := Map()
        for item in optionsList {
            optVal  := (item[1] == "Plain") ? "" : item[1]
            ; Proportional font, so no column padding: collapse the monospace-alignment spaces.
            btnText := item[1] "  " RegExReplace(item[2], "\s+", " ")
            ctrl := this.MainForm.AddRadio("x" panelX " y+2 w" panelW " h22", btnText)
            ; Bind() passes the values at creation time; a fat-arrow closure would
            ; share the loop variable and every radio would apply the last one.
            act := ((opt, fn, *) => UIActions.SetOption(opt, fn)).Bind(optVal, item[3])
            ctrl.OnEvent("Click", act)
            this.Controls["OptionsRadioActions"][ctrl.Hwnd] := act   ; EnterKeyHandler() fires these
            ctrl.OnEvent("ContextMenu", (*) => UIActions.ClearRadioButtons()) ; same as the Exam radios: drop * and ?
            ; Registered by name so F1 finds it (GetFocusedControl walks UI.Controls).  The
            ; explanation and examples live in the help system, not in a hover tooltip.
            this.Controls["OptRadio_" item[1]] := ctrl
            HelpSystem.helpTexts["OptRadio_" item[1]] := item[4]
            this.Controls["OptionsPaneControls"].Push(ctrl)
            this.Controls["OptionsRadios"][UIActions.OptionsKey(optVal != "", InStr(optVal, "*"), InStr(optVal, "?"), InStr(optVal, "C"))] := ctrl
        }

        ; Back to the form's own font.  SetFont() with no parameters resets the typeface
        ; too; a size alone would leave Courier New in force.
        this.MainForm.SetFont()
        this.MainForm.SetFont(Config.DefaultFontSize (Config.FontColor != "" ? " c" SubStr(Config.FontColor, -6) : ""))

        ; "Control Panel" toggle, directly under the last radio.  Width only, so it
        ; auto-sizes to the same height as the other buttons (an explicit h needs a w anyway).
        ctrl := this.MainForm.AddButton("x" panelX " y+2 w" panelW, "Control Panel") ; y re-set by PlaceSidePane()
        ctrl.OnEvent("Click", (*) => UIActions.ToggleSideControlPane())
        this.Controls["SideCPToggle"] := ctrl
        this.Controls["OptionsPaneControls"].Push(ctrl)

        this._CreateSideControlPane(panelX, panelW)
        this.PlaceSidePane()

        ; The Options box drives the Function check, the Exam radios and these radios.
        ; Registered here, after the radios exist.
        this.Controls["OptionsEdit"].OnEvent("Change", (*) => UIActions.OnOptionsEditChanged())
    }

    static GetOptionsPaneControls() {
        return this.Controls["OptionsPaneControls"]
    }

    ; DarkModeButtons: Windows draws themed push buttons itself, so BackColor never
    ; reaches them.  Its DarkMode_Explorer style (Win10 1809+) is the dark look a
    ; button can take.  Runs after every pane is built; hidden buttons are included.
    static _ApplyDarkButtons() {
        if !Config.DarkModeButtons || !this.IsDarkColor(Config.FormColor)
            return
        for hwnd, ctrl in this.MainForm
            if (ctrl.Type = "Button") ; push buttons only; checkboxes/radios keep the font color
                DllCall("uxtheme\SetWindowTheme", "Ptr", hwnd, "Str", "DarkMode_Explorer", "Ptr", 0)
    }

    ; True for a color like "0x2C2C2C" whose perceived brightness is under half.
    static IsDarkColor(color) {
        if !RegExMatch(color, "i)([0-9a-f]{6})$", &m)
            return false
        v := Integer("0x" m[1])
        return (0.299 * (v >> 16 & 0xFF) + 0.587 * (v >> 8 & 0xFF) + 0.114 * (v & 0xFF)) < 128
    }

    ; Narrow copy of the Control Pane for the right column.  It reuses the left pane's
    ; buttons -- so the same [ControlButtons] filtering, close-after behaviour and icons
    ; -- with short captions; a shortened caption shows the full one on hover.
    static _CreateSideControlPane(x, w) {
        static shortNames := Map(
            "PersonalHotstrings",    "Personal Hotstrings",
            "ACLogContinuous",       "AC Continuous Log",
            "ACAnalyze",             "Analyze AC Log",
            "BSLog",                 "Backspace Log",
            "RemovedHS",             "Removed HotStrings",
            "MCAnalyze",             "Analyze MC Log",
            "Report",                "HotString Report",
            "SettingsMan",           "Settings Manager",
            "SettingsDash",          "Settings Dashboard",
            "HotkeyHub",             "Hotkey Reference",
            "Suggester",             "Hotstring Suggester",
            "HsAnalyzer",            "Hotstring Analyzer",
            "HsAuditor",             "Hotstring Auditor",
            "ExtractMisspellings",   "Find Misspellings",
            "TypoInvaders",          "TypoInvaders",
            "ConflictLocator",       "Conflict Locator",
            "Updater",               "Check for Updates",
            "LibraryMerge",          "Merge Libraries",
            "BulkFunctionizer",      "Bulk Functionizer",
            "NonWords",              "Non-Word List",
            "OpenFolder",            "AutoCorrect2 Folder",
            "GitHub",                "GitHub Repository"
        )
        ; Parallel arrays, like ControlButtons / ControlButtonNames / ControlButtonActions,
        ; so EnterKeyHandler() and the help lookup treat these buttons the same way.
        this.Controls["SideCPButtons"] := []
        this.Controls["SideCPNames"]   := []
        this.Controls["SideCPActions"] := []
        this.MainForm.SetFont("s10")
        for i, leftBtn in this.Controls["ControlButtons"] {
            name   := this.Controls["ControlButtonNames"][i]
            action := this.Controls["ControlButtonActions"][i]
            full   := Trim(leftBtn.Text)
            label  := shortNames.Has(name) ? shortNames[name] : full
            ; Position is set by PlaceSidePane().  +Left: icon and caption left-aligned.
            btn := this.MainForm.AddButton("x" x " y+2 w" w " h24 +Left", " " label)
            btn.OnEvent("Click", action)
            if (hIcon := SendMessage(0xF6, 1, 0, leftBtn))   ; BM_GETIMAGE: share the left button's icon
                SendMessage(0xF7, 1, hIcon, btn)             ; BM_SETIMAGE
            this.Controls["SideCPButtons"].Push(btn)
            this.Controls["SideCPNames"].Push(name)
            this.Controls["SideCPActions"].Push(action)
        }
        this.MainForm.SetFont(Config.DefaultFontSize)
    }

    ; The toggle sits on the Append row and the side buttons stack under it.  Called at
    ; creation and from Resize(): Make Bigger moves the Append row down and the pane right.
    ; Stacked from GetPos rather than fixed offsets, so it holds at any DPI.
    static PlaceSidePane() {
        ; Anchor to the last Options radio, not the Append row: Make Bigger moves the
        ; Append row down, but the radios stay put, so the toggle must follow the radios.
        last := this.Controls["OptionsPaneControls"][-2]   ; [-1] is the toggle itself
        last.GetPos(, &ry, , &rh)
        this.Controls["SideCPToggle"].GetPos(&x, , , &h)
        y := ry + rh + 2
        this.Controls["SideCPToggle"].Move(x, y)
        y += h + 4
        for btn in this.Controls["SideCPButtons"] {
            btn.Move(x, y)
            btn.GetPos(, , , &h)
            y += h + 2
        }
    }

    ; Create the control pane (initially hidden)
    static _CreateControlPane() {
        Debug("In UI class, at top of _CreateControlPane()")
        ; Configuration for control panel buttons
        this.Controls["ControlPanelLabel"] := this.MainForm.AddText("center c" this.DeltaColor " ym+265 h22 xm w" Config.DefaultWidth, "Secret Control Panel!")
        
        this.MainForm.SetFont("s10")
        
        ; Initialize the buttons array
        this.controlButtons := []
        
        ; Add always-present buttons first
        this.controlButtons.Push({
            name: "OpenLibrary",
            text: " HotString Library", 
            action: (*) => UIActions.OpenHotstringLibrary(),
            icon: A_ScriptDir "\..\Resources\Icons\library-Blue.ico"
        })

        ; Check if PersonalHotstrings file is present, add button.
        if FileExist(Config.BoilerplateHotstringLibrary) {
            this.controlButtons.Push({
                name: "PersonalHotstrings",
                text: " Personal Hotstrings File", 
                ; Open in the editor at the last line, like the OpenLibrary button.  Run() on an
                ; .ahk EXECUTES it (shell "open" verb = AutoHotkey), i.e. a second AHK process.
                action: (*) => Utils.OpenFileAtLine(Config.BoilerplateHotstringLibrary, Utils.CountFileLines(Config.BoilerplateHotstringLibrary)),
                icon: A_ScriptDir "\..\Resources\Icons\library-Blue.ico"
            })
        }
        
        
        if (Config.EnableLogging = 1) {
            this.controlButtons.Push({
                name: "ACLog",
                text: " AutoCorrection Log", 
                action: (*) => Utils.OpenFileAtEnd(Config.AutoCorrectsLogFile),
                icon: A_ScriptDir "\..\Resources\Icons\log-Blue.ico"
            })
            
            this.controlButtons.Push({
                name: "ACLogContinuous",
                text: " AutoCorrection Continuous Log", 
                action: (*) => Utils.OpenFileAtEnd(Config.ACLogContinuousFile),
                icon: A_ScriptDir "\..\Resources\Icons\log-Blue.ico"
            })
            
            this.controlButtons.Push({
                name: "ACAnalyze",
                text: " Analyze AutoCorrection Log !^+Q", 
                action: (*) => Run(Config.AcLogAnalyzer),
                icon: A_ScriptDir "\..\Resources\Icons\AcAnalysis.ico"
            })
            
            this.controlButtons.Push({
                name: "BSLog",
                text: " Backspace Context Log", 
                action: (*) => Utils.OpenFileAtEnd(Config.ErrContextLog),
                icon: A_ScriptDir "\..\Resources\Icons\log-Blue.ico"
            })
            
            this.controlButtons.Push({
                name: "RemovedHS",
                text: " Removed HotStrings List", 
                action: (*) => Utils.OpenFileAtEnd(Config.RemovedHsFile),
                icon: A_ScriptDir "\..\Resources\Icons\missing-Blue.ico"
            })
        }
        
        ; Add remaining buttons regardless of logging status
        this.controlButtons.Push({
            name: "MCLog",
            text: " Manual Correction Log", 
            action: (*) => Utils.OpenFileAtEnd("..\Data\ManualCorrectionsLog.txt"),
            icon: A_ScriptDir "\..\Resources\Icons\log-Blue.ico"
        })

        this.controlButtons.Push({
            name: "MCLogContinuous",
            text: " MC Log Continuous", 
            action: (*) => Utils.OpenFileAtEnd("..\Data\MCLogContinuous.txt"),
            icon: A_ScriptDir "\..\Resources\Icons\log-Blue.ico"
        })
        
        this.controlButtons.Push({
            name: "MCAnalyze",
            text: " Analyze Manual Correction Log #^+Q", 
            action: (*) => Run("MCLogger.exe /script MCLogger.ahk analyze"),
            icon: A_ScriptDir "\..\Resources\Icons\JustLog.ico"
        })
        
        this.controlButtons.Push({
            name: "Report",
            text: " Report HotStrings and Potential Fixes", 
            action: (*) => StringAndFixReport(),
            icon: A_ScriptDir "\..\Resources\Icons\report-Blue.ico"
        })
        
        this.controlButtons.Push({
            name: "SettingsMan",
            text: " Configuration Settings Manager", 
            action: (*) => Run(Config.SettingsManager),
            icon: A_ScriptDir "\..\Resources\Icons\settings-Blue.ico"
        })

        this.controlButtons.Push({
            name: "SettingsDash",
            text: " Settings Dashboard",
            action: (*) => OpenSettingsDashboard(),
            icon: A_ScriptDir "\..\Resources\Icons\settingsDash-Blue.ico"
        })
                
        ; Check if tool is present, add button.
        if FileExist("..\Tools\HotkeyHub.exe") {
            this.controlButtons.Push({
                name: "HotkeyHub",
                text: " Hotkey Reference Tool", 
                action: (*) => Run("..\Tools\HotkeyHub.exe"),
                icon: A_ScriptDir "\..\Resources\Icons\blue-questionmark.ico"
            })
        }
        
        ; Check if Suggester tool is present, add button.
        if FileExist("..\Tools\Suggester.exe") {
            this.controlButtons.Push({
                name: "Suggester",
                text: " Hotstring Suggester Tool", 
                action: (*) => Run("..\Tools\Suggester.exe"),
                icon: A_ScriptDir "\..\Resources\Icons\lightbulb-Blue.ico"
            })
        }
        
        ; Check if analysis tool is present, add button.
        if FileExist("..\Tools\HotstringAnalyzer.exe") {
            this.controlButtons.Push({
                name: "HsAnalyzer",
                text: " Hotstring Analyzer Tool", 
                action: (*) => Run("..\Tools\HotstringAnalyzer.exe"),
                icon: A_ScriptDir "\..\Resources\Icons\lightbulb-Blue.ico"
            })
        }

        ; Whole-library firing-order audit (plain .ahk, run with our own interpreter).
        if FileExist("..\Tools\HotstringAuditor.ahk") {
            this.controlButtons.Push({
                name: "HsAuditor",
                text: " Hotstring Auditor (firing-order scan)",
                action: (*) => Run('"' A_AhkPath '" "..\Tools\HotstringAuditor.ahk"'),
                icon: A_ScriptDir "\..\Resources\Icons\lightbulb-Blue.ico"
            })
        }
        
        ; Check if tool is present, add button.
        if FileExist("..\Tools\ExtractPotentialMisspellings.exe") {
            this.controlButtons.Push({
                name: "ExtractMisspellings",
                text: " Extract Potential Misspellings", 
                action: (*) => Run("..\Tools\ExtractPotentialMisspellings.exe"),
                icon: A_ScriptDir "\..\Resources\Icons\tweezers-Blue.ico"
            })
        }
        
        ; Check if "tool" is present, add button.
        if FileExist("..\Tools\TypoInvaders.exe") {
            this.controlButtons.Push({
                name: "TypoInvaders",
                text: " Play TypoInvaders", 
                action: (*) => Run("..\Tools\TypoInvaders.exe"),
                icon: A_ScriptDir "\..\Resources\Icons\Invaders-Blue.ico"
            })
        }
        
        ; Check if tool is present, add button.
        if FileExist("..\Tools\ConflictingStringLocator.exe") {
            this.controlButtons.Push({
                name: "ConflictLocator",
                text: " Conflicting String Locator Tool", 
                action: (*) => Run("..\Tools\ConflictingStringLocator.exe"),
                icon: A_ScriptDir "\..\Resources\Icons\conflict-Blue.ico"
            })
        }
        
        ; Check if tool is present, add button.
        if FileExist("..\Tools\Updater.exe") {
            this.controlButtons.Push({
                name: "Updater",
                text: " Check GitHub for Updates", 
                action: (*) => Run("..\Tools\Updater.exe"),
                icon: A_ScriptDir "\..\Resources\Icons\update-Blue.ico"
            })
        }

        ; Check if tool is present, add button.
        if FileExist("..\Tools\LibraryMerge.exe") {
            this.controlButtons.Push({
                name: "LibraryMerge",
                text: " Merge a Newer AutoCorrect Library", 
                action: (*) => Run("..\Tools\LibraryMerge.exe"),
                icon: A_ScriptDir "\..\Resources\Icons\diff-files-Blue.ico"
            })
        }
        
        ; Check if tool is present, add button.
        if FileExist("..\Tools\BulkFunctionizer.exe") {
            this.controlButtons.Push({
                name: "BulkFunctionizer",
                text: " Functionize Hotstrings", 
                action: (*) => Run("..\Tools\BulkFunctionizer.exe"),
                icon: A_ScriptDir "\..\Resources\Icons\function-Blue.ico"
            })
        }

        ; Buttons from optional #Include modules
        for extraBtn in this.ExtraControlButtons
            this.controlButtons.Push(extraBtn)

        ; Open containing folder
        SplitPath(A_ScriptDir,, &parentDir)
        if (Config.FileManager = "" || !FileExist(Config.FileManager))
            fm := "explorer.exe"
        else
            fm := Config.FileManager
        this.controlButtons.Push({
            name: "OpenFolder",
            text: " Go to AutoCorrect2 Folder",
            action: (*) => Run("`"" fm "`" `"" parentDir "`""),
            icon: A_ScriptDir "\..\Resources\Icons\open-file-Blue.ico"
        })

        ; Open github in web browser
        this.controlButtons.Push({
            name: "GitHub",
            text: " Go to GitHub Repository", 
            action: (*) => Run("https://github.com/kunkel321/AutoCorrect2"),
            icon: A_ScriptDir "\..\Resources\Icons\github-Blue.ico"
        })

        ; Check if color theme settings exist, add theme button if they do
        if FileExist("..\Data\colorThemeSettings.ini") {
            this.controlButtons.Push({
                name: "Theme",
                text: " Change Color Theme", 
                action: (*) => Run("..\Tools\ColorThemeIntegrator.exe"),
                icon: A_ScriptDir "\..\Resources\Icons\color-Blue.ico"
            })
        }
        
        ; Create all buttons based on configuration.
        ; Each entry in this.controlButtons has a 'name' key that maps to [ControlButtons] in the ini.
        ; If the name is absent from the ini, the button is shown with stay-open behavior (safe default).
        ; ControlButtons, ControlButtonNames and ControlButtonActions are PARALLEL arrays --
        ; same length, same order. Names[i] is the stable ini name of Buttons[i], which lets
        ; the help system identify a button without string-matching its caption (so captions
        ; can be reworded freely). Actions[i] is the same wrapped click handler bound to the
        ; button's Click event, which lets EnterKeyHandler() fire a focused CP button.
        this.Controls["ControlButtons"] := []
        this.Controls["ControlButtonNames"] := []
        this.Controls["ControlButtonActions"] := []
        
        for buttonConfig in this.controlButtons {
            ; Check visibility: absent from ini → show by default.
            cfg := Config.ControlButtonCfg.Get(buttonConfig.name, {show: true, close: false})
            if !cfg.show
                continue

            ; Wrap action: if close=true, hide MainForm after running the action.
            ; Fat-arrow lambdas in AHK v2 close over variables by REFERENCE, so all
            ; loop iterations would share the same variable and end up calling the last
            ; one. Using Func.Bind() passes action and doClose BY VALUE at creation time.
            action  := buttonConfig.action
            doClose := cfg.close
            wrappedAction := _ControlBtnAction.Bind(action, doClose)

            ; Control Button size and spacing set with "y+2 h24" here.
            button := this.MainForm.AddButton("y+2 h24 xm w" Config.DefaultWidth, buttonConfig.text)
            button.OnEvent("click", wrappedAction)
            
            if buttonConfig.icon
                try this._SetButtonIcon(button, buttonConfig.icon)
                
            this.Controls["ControlButtons"].Push(button)
            this.Controls["ControlButtonNames"].Push(buttonConfig.name)
            this.Controls["ControlButtonActions"].Push(wrappedAction)
        }
    }
    ; Set icon for a button
    static _SetButtonIcon(ButtonCtrl, IconFile) {
        hIcon := DllCall("LoadImage", "Ptr", 0, "Str", IconFile, "UInt", 1, "Int", 24, "Int", 24, "UInt", 0x10) 
        if (Config.DarkModeButtons && this.IsDarkColor(Config.FormColor))
            hIcon := this._LightenIcon(hIcon)
        SendMessage(0xF7, 1, hIcon, ButtonCtrl.Hwnd)
    }

    ; Lifts every pixel of an icon most of the way to white, keeping its hue and
    ; alpha: the dark blue icons vanish on DarkModeButtons' dark grey.  An icon with
    ; no alpha channel comes back unchanged.
    static _LightenIcon(hIcon) {
        static LIFT := 0.6                       ; 0 = unchanged, 1 = white
        ii := Buffer(8 + 3 * A_PtrSize, 0)       ; ICONINFO
        if !hIcon || !DllCall("GetIconInfo", "Ptr", hIcon, "Ptr", ii)
            return hIcon
        hbmMask := NumGet(ii, 8 + A_PtrSize, "Ptr"), hbmColor := NumGet(ii, 8 + 2 * A_PtrSize, "Ptr")
        bm := Buffer(16 + 2 * A_PtrSize, 0)      ; BITMAP
        DllCall("GetObject", "Ptr", hbmColor, "Int", bm.Size, "Ptr", bm)
        w := NumGet(bm, 4, "Int"), h := NumGet(bm, 8, "Int")
        bi := Buffer(40, 0)                      ; BITMAPINFOHEADER: 32 bpp, top-down
        NumPut("UInt", 40, "Int", w, "Int", -h, "UShort", 1, "UShort", 32, bi)
        px := Buffer(w * h * 4)
        hdc := DllCall("GetDC", "Ptr", 0, "Ptr")
        DllCall("GetDIBits", "Ptr", hdc, "Ptr", hbmColor, "UInt", 0, "UInt", h, "Ptr", px, "Ptr", bi, "UInt", 0)
        hasAlpha := false
        Loop w * h {
            o := (A_Index - 1) * 4
            if !NumGet(px, o + 3, "UChar")
                continue
            hasAlpha := true
            Loop 3 {
                c := NumGet(px, o + A_Index - 1, "UChar")
                NumPut("UChar", Round(c + (255 - c) * LIFT), px, o + A_Index - 1)
            }
        }
        hNew := 0
        if hasAlpha {
            dib := DllCall("CreateDIBSection", "Ptr", hdc, "Ptr", bi, "UInt", 0, "Ptr*", &bits := 0, "Ptr", 0, "UInt", 0, "Ptr")
            DllCall("RtlMoveMemory", "Ptr", bits, "Ptr", px, "UPtr", px.Size)
            NumPut("Ptr", dib, ii, 8 + 2 * A_PtrSize)
            hNew := DllCall("CreateIconIndirect", "Ptr", ii, "Ptr")
            DllCall("DeleteObject", "Ptr", dib)
        }
        DllCall("ReleaseDC", "Ptr", 0, "Ptr", hdc)
        DllCall("DeleteObject", "Ptr", hbmMask), DllCall("DeleteObject", "Ptr", hbmColor)
        if !hNew
            return hIcon
        DllCall("DestroyIcon", "Ptr", hIcon)
        return hNew
    }
    
    ; Set up event handlers for all controls
    static _SetupEventHandlers() {
        ; Trigger section events
        this.Controls["TriggerEdit"].OnEvent("Change", (*) => UIActions.OnTriggerChanged())
        
        ; Replacement section events
        this.Controls["SizeToggle"].OnEvent("Click", (*) => UIActions.ToggleSize())
        this.Controls["SymbolToggle"].OnEvent("Click", (*) => UIActions.ToggleSymbols())
        this.Controls["WrapToggle"].OnEvent("Click", (*) => UIActions.ToggleNewlineFormat())
        this.Controls["FuncHelperButton"].OnEvent("Click", (*) => UIActions.ToggleOptionsPane())
        this.Controls["ReplacementEdit"].OnEvent("Change", (*) => UIActions.FilterWordLists())
        this.Controls["ReplacementEdit"].OnEvent("Change", (*) => UIActions.UpdateToggleButtonText())
        this.Controls["ReplacementEdit"].OnEvent("Change", (*) => SpellMark.Refresh())
        this.Controls["ReplacementEdit"].OnEvent("Focus", (ctrl, *) => State.CurrentEdit := ctrl)
        
        ; Comment section events — checkbox interdependencies
        this.Controls["FunctionCheck"].OnEvent("Click", (*) => UIActions.OnFunctionCheckClick())
        this.Controls["PasteCheck"].OnEvent("Click",    (*) => UIActions.OnPasteLogCheckClick())
        this.Controls["LogCheck"].OnEvent("Click",      (*) => UIActions.OnPasteLogCheckClick())
        
        ; Button section events
        this.Controls["AppendButton"].OnEvent("Click", (*) => UIActions.OnAppendButtonClick())
        this.Controls["CheckButton"].OnEvent("Click", (*) => UIActions.OnCheckButtonClick())
        this.Controls["ExamButton"].OnEvent("Click", (*) => UIActions.OnExamButtonClick())
        this.Controls["ExamButton"].OnEvent("ContextMenu", (*) => UIActions.OnExamButtonRightClick())
        this.Controls["SpellButton"].OnEvent("Click", (*) => UIActions.OnSpellButtonClick())
        this.Controls["LookButton"].OnEvent("Click", (*) => UIActions.OnLookButtonClick())
        this.Controls["LookButton"].OnEvent("ContextMenu", (*) => UIActions.OnLookButtonRightClick())
        this.Controls["CancelButton"].OnEvent("Click", (*) => UIActions.OnCancelButtonClick())
        
        ; Exam pane events
        this.Controls["LeftTrimButton"].OnEvent("Click", (*) => UIActions.TrimLeft())
        this.Controls["RightTrimButton"].OnEvent("Click", (*) => UIActions.TrimRight())
        
        this.Controls["BeginningRadio"].OnEvent("Click", (*) => UIActions.FilterWordLists())
        this.Controls["BeginningRadio"].OnEvent("ContextMenu", (*) => UIActions.ClearRadioButtons())
        this.Controls["MiddleRadio"].OnEvent("Click", (*) => UIActions.FilterWordLists())
        this.Controls["MiddleRadio"].OnEvent("ContextMenu", (*) => UIActions.ClearRadioButtons())
        this.Controls["EndingRadio"].OnEvent("Click", (*) => UIActions.FilterWordLists())
        this.Controls["EndingRadio"].OnEvent("ContextMenu", (*) => UIActions.ClearRadioButtons())
        
        this.Controls["UndoButton"].OnEvent("Click", (*) => (GetKeyState("Shift") ? UIActions.RestartFromOriginal() : UIActions.Undo()))
        this.Controls["UndoButton"].OnEvent("ContextMenu", (*) => UIActions.RestartFromOriginal())
        
        this.Controls["TriggerMatchesEdit"].OnEvent("Focus", (ctrl, *) => State.CurrentEdit := ctrl)
        this.Controls["ReplacementMatchesEdit"].OnEvent("Focus", (ctrl, *) => State.CurrentEdit := ctrl)
        
        ; Main form events
        this.MainForm.OnEvent("Close", (*) => UIActions.OnCancelButtonClick())
    }
    
	; Set up hotkeys specific to the HotString Helper form
	static SetupFormHotkeys() {
		; These hotkeys only apply when the form is active
        HotIfWinActive "ahk_id " this.MainForm.Hwnd ; Hotstring Helper
		
		; Enter::  ; Press key / Type / Append ; Hide
		Hotkey "$Enter", (*) => this.EnterKeyHandler()
		
		; +Left:: ; Jump to Trigger edit box ; Hide
		Hotkey "+Left", (*) => this.ShiftLeftHandler()

		; +Right:: ; Jump to Replacement edit box ; Hide
		Hotkey "+Right", (*) => this.ShiftRightHandler()
		
		; Esc:: ; Hide HH form ; Hide
		Hotkey "Esc", (*) => UIActions.OnCancelButtonClick()
		
		; ^z:: ; Undo trim ; Hide
		; ^+z:: ; Undo all trims (reset) ; Hide
		Hotkey "^z", (*) => UIActions.Undo()
		Hotkey "^+z", (*) => UIActions.RestartFromOriginal()
		
		; Font size adjustment
        ; ^Up:: ; Bigger font ; Hide
        ; ^WheelUp:: ; Bigger font ; Hide
        ; ^Down:: ; Smaller font ; Hide
        ; ^WheelDown:: ; Smaller font ; Hide
		Hotkey "^Up", (*) => UIActions.SetLargeFont()
		Hotkey "^WheelUp", (*) => UIActions.SetLargeFont()
		Hotkey "^Down", (*) => UIActions.SetNormalFont()
		Hotkey "^WheelDown", (*) => UIActions.SetNormalFont()
		
		; Turn off window-specific behavior when done
		HotIfWinActive ""
	}

	; Handler for Enter key
	static EnterKeyHandler() {
		if this.Controls["ReplacementEdit"].Focused {
			if this.Controls["SymbolToggle"].Text = "Hide Symbols"
				return
			Send("{Enter}")
		} else {
			; Orthodox Windows behavior: if a button is focused, activate that button.
			; Otherwise fall back to the default action (Append).
			try {
				focusedHwnd := ControlGetFocus("ahk_id " this.MainForm.Hwnd)
			} catch {
				UIActions.OnAppendButtonClick()
				return
			}
			; Check for checkbox (FunctionCheck) — toggle via its handler (updates options box and beeps)
			if this.Controls.Has("FunctionCheck") && this.Controls["FunctionCheck"].Hwnd = focusedHwnd {
				this.Controls["FunctionCheck"].Value := !this.Controls["FunctionCheck"].Value
				UIActions.OnFunctionCheckClick()
				return
			}
			; Check for PasteCheck and LogCheck — toggle via shared handler
			if this.Controls.Has("PasteCheck") && this.Controls["PasteCheck"].Hwnd = focusedHwnd {
				this.Controls["PasteCheck"].Value := !this.Controls["PasteCheck"].Value
				UIActions.OnPasteLogCheckClick()
				return
			}
			if this.Controls.Has("LogCheck") && this.Controls["LogCheck"].Hwnd = focusedHwnd {
				this.Controls["LogCheck"].Value := !this.Controls["LogCheck"].Value
				UIActions.OnPasteLogCheckClick()
				return
			}
			; Check for AC/BP radios — selecting one just sets its value (group handles the other)
			if this.Controls.Has("ACRadio") && this.Controls["ACRadio"].Hwnd = focusedHwnd {
				this.Controls["ACRadio"].Value := 1
				return
			}
			if this.Controls.Has("BPRadio") && this.Controls["BPRadio"].Hwnd = focusedHwnd {
				this.Controls["BPRadio"].Value := 1
				return
			}
			; Check for Beg/Mid/End radios — selecting one also updates options box via FilterWordLists()
			if this.Controls.Has("BeginningRadio") && this.Controls["BeginningRadio"].Hwnd = focusedHwnd {
				this.Controls["BeginningRadio"].Value := 1
				UIActions.FilterWordLists()
				return
			}
			if this.Controls.Has("MiddleRadio") && this.Controls["MiddleRadio"].Hwnd = focusedHwnd {
				this.Controls["MiddleRadio"].Value := 1
				UIActions.FilterWordLists()
				return
			}
			if this.Controls.Has("EndingRadio") && this.Controls["EndingRadio"].Hwnd = focusedHwnd {
				this.Controls["EndingRadio"].Value := 1
				UIActions.FilterWordLists()
				return
			}
			; Options Reference radios: Enter picks that combination (like clicking it).
			if this.Controls.Has("OptionsRadioActions") && this.Controls["OptionsRadioActions"].Has(focusedHwnd) {
				this.Controls["OptionsRadioActions"][focusedHwnd]()
				return
			}
			static buttonActions := Map(
				"AppendButton",    () => UIActions.OnAppendButtonClick(),
				"CheckButton",     () => UIActions.OnCheckButtonClick(),
				"ExamButton",      () => UIActions.OnExamButtonClick(),
				"SpellButton",     () => UIActions.OnSpellButtonClick(),
				"LookButton",      () => UIActions.OnLookButtonClick(),
				"CancelButton",    () => UIActions.OnCancelButtonClick(),
				"UndoButton",      () => UIActions.Undo(),
				"LeftTrimButton",  () => UIActions.TrimLeft(),
				"RightTrimButton", () => UIActions.TrimRight(),
				"HelpButton",      () => HelpSystem.ShowHelp(true),
				"SizeToggle",      () => UIActions.ToggleSize(),
				"SymbolToggle",    () => UIActions.ToggleSymbols(),
				"WrapToggle",      () => UIActions.ToggleNewlineFormat(),
				"FuncHelperButton", () => UIActions.ToggleOptionsPane(),
				"SideCPToggle",    () => UIActions.ToggleSideControlPane()
			)
			for btnName, action in buttonActions {
				if this.Controls.Has(btnName) && this.Controls[btnName].Hwnd = focusedHwnd {
					action()
					return
				}
			}
			; Control Pane buttons are NOT named entries in this.Controls -- they live in the
			; ControlButtons parallel arrays -- so the Map above can never match them. Without
			; this block, Enter on a focused CP button would fall through to the Append default.
			; ControlButtonActions[i] is the same wrapped handler bound to the button's Click
			; event, so firing it here honors the button's [ControlButtons] close=true setting.
			if this.Controls.Has("ControlButtons") {
				for index, cpButton in this.Controls["ControlButtons"] {
					if cpButton.Hwnd = focusedHwnd {
						this.Controls["ControlButtonActions"][index]()
						return
					}
				}
			}
			if this.Controls.Has("SideCPButtons") {
				for index, cpButton in this.Controls["SideCPButtons"] {
					if cpButton.Hwnd = focusedHwnd {
						this.Controls["SideCPActions"][index]()
						return
					}
				}
			}
			UIActions.OnAppendButtonClick()
		}
	}

	; Handler for Shift+Left combo
	static ShiftLeftHandler() {
		this.Controls["TriggerEdit"].Focus()
		Send "{Home}"
	}
    
	; Handler for Shift+Right combo
	static ShiftRightHandler() {
		this.Controls["ReplacementEdit"].Focus()
		Send "{End}"
	}
    
    ; Get all controls in the exam pane for showing/hiding
    static GetExamPaneControls() {
        return [
            this.Controls["LeftTrimButton"],
            this.Controls["DeltaStringBlue"],
            this.Controls["DeltaStringRedLeft"],
            this.Controls["DeltaStringRedRight"],
            this.Controls["RightTrimButton"],
            this.Controls["BeginningRadio"],
            this.Controls["MiddleRadio"],
            this.Controls["EndingRadio"],
            this.Controls["UndoButton"],
            this.Controls["TriggerFreqLabel"],
            this.Controls["ReplacementFreqLabel"],
            this.Controls["TriggerMatchLabel"],
            this.Controls["ReplacementMatchLabel"],
            this.Controls["TriggerMatchesEdit"],
            this.Controls["ReplacementMatchesEdit"]
        ]
    }
    
    ; Get all controls in the control pane for showing/hiding
    static GetControlPaneControls() {
        controls := [this.Controls["ControlPanelLabel"]]
        
        for button in this.Controls["ControlButtons"]
            controls.Push(button)
            
        return controls
    }

    ; Resize the form based on current size state
    static Resize(isLarge) {
        hFactor := isLarge ? Config.HeightSizeIncrease : 0
        wFactor := isLarge ? Config.DefaultWidth + Config.WidthSizeIncrease : Config.DefaultWidth
        
        ; Resize and reposition controls
        this.Controls["TriggerEdit"].Move(, , wFactor - 90) ; same widths as at creation, so Bigger->Smaller lands back exactly
        this.Controls["ReplacementEdit"].Move(, , wFactor - 1, hFactor + 100)
        
        ; Comment label Y position is the same with or without radio buttons (x differs
        ; but is set once at control creation, not here). Keep this as a single line.
        this.Controls["CommentLabel"].Move(, hFactor + 182)
        
        this.Controls["CommentEdit"].Move(, hFactor + 200, wFactor - 60)
        this.Controls["FunctionCheck"].Move(, hFactor + 182)
        this.Controls["PasteCheck"].Move(,    hFactor + 182)
        this.Controls["LogCheck"].Move(,      hFactor + 182)
        
        ; Move radio buttons if they exist (dual library support)
        if this.Controls.Has("ACRadio") {
            ; Radio buttons are positioned relative to replacement box
            ; AC: y+5 from replacement (which ends at ~107), so around Y=112
            ; BP: y+2 below AC, so around Y=129
            this.Controls["ACRadio"].Move(, hFactor + 190)
            this.Controls["BPRadio"].Move(, hFactor + 212)
        }
        
        ; Move buttons
        this.Controls["AppendButton"].Move(, hFactor + 234)
        this.Controls["CheckButton"].Move(, hFactor + 234)
        this.Controls["ExamButton"].Move(, hFactor + 234)
        this.Controls["SpellButton"].Move(, hFactor + 234)
        this.Controls["LookButton"].Move(, hFactor + 234)
        this.Controls["CancelButton"].Move(, hFactor + 234)
        ; Options Reference pane rides the right edge (created at DefaultWidth + 28)
        for ctrl in this.GetOptionsPaneControls()
            ctrl.Move(wFactor + 28)
        this.PlaceSidePane()
        
        ; Update form
        this.MainForm.Show(WindowPos.Keep())
    }

    ; Set initial focus based on configuration
    static SetInitialFocus() {
        focusTarget := Config.InitialFocusTarget
        
        ; Validate the focus target - if invalid or empty, default to "auto"
        if (focusTarget = "" || !InStr("options|trigger|replacement|comment|auto", focusTarget)) {
            focusTarget := "auto"
        }
        
        ; Determine which control to focus
        switch focusTarget {
            case "options":
                this.Controls["OptionsEdit"].Focus()
            case "trigger":
                this.Controls["TriggerEdit"].Focus()
            case "replacement":
                this.Controls["ReplacementEdit"].Focus()
            case "comment":
                this.Controls["CommentEdit"].Focus()
            case "auto":
                ; Auto mode: choose based on entry type
                if State.IsBoilerplate {
                    ; Boilerplate entry - focus replacement
                    this.Controls["TriggerEdit"].Focus()
                }
                else {
                    ; AutoCorrect entry or undetermined - focus trigger
                    this.Controls["ReplacementEdit"].Focus()
                }
        }
    }
}

; =============== UI ACTIONS ===============

class UIActions {
	static ValidityDialog := 0 
    ; Shows or hides the examination pane controls
    static ShowHideExamPane(visible := false) {
        for ctrl in UI.GetExamPaneControls()
            ctrl.Visible := visible
        
        ; Load dictionary in a TRUE background thread instead of blocking the message loop
        if visible {
            ; Don't load dictionary on first show - load it much later, after UI is responsive
            SetTimer(() => Dictionary.StartBackgroundLoad(), -3000)  ; Load after 3 seconds, not immediately
        }
        
        State.ExamPaneOpen := visible
    }

    static UpdateDeltaString() {
        ; Get current trigger and replacement values
        triggerText := UI.Controls["TriggerEdit"].Text
        replacementText := UI.Controls["ReplacementEdit"].Text
        
        ; Recalculate and update the delta string
        this.ExamineWords(triggerText, replacementText)
    }
    
    ; Update the three-layer DeltaString display based on current trim counts (NEW)
    static UpdateDeltaStringDisplay() {
        if !State.OrigDeltaString {
            return  ; Nothing to display
        }
        
        deltaStr := State.OrigDeltaString
        totalLen := StrLen(deltaStr)
        
        ; Calculate lengths for each section
        leftTrimLen := State.DeltaTrimLeft
        rightTrimLen := State.DeltaTrimRight
        middleLen := totalLen - leftTrimLen - rightTrimLen
        
        ; Boundary check: prevent over-trimming
        if (middleLen < 0) {
            leftTrimLen := 0
            rightTrimLen := 0
            middleLen := totalLen
        }
        
        ; === Blue Layer (full original string, always visible as background) ===
        blueText := deltaStr
        
        ; === Red Left Layer (left-trimmed chars in red + spaces for alignment) ===
        redLeftText := ""
        if (leftTrimLen > 0) {
            redLeftText := SubStr(deltaStr, 1, leftTrimLen)
            ; Add spaces for the rest of the string length (monospaced font alignment)
            Loop (totalLen - leftTrimLen) {
                redLeftText .= " "
            }
        } else {
            ; All spaces if nothing trimmed from left
            Loop totalLen {
                redLeftText .= " "
            }
        }
        
        ; === Red Right Layer (spaces + right-trimmed chars in red) ===
        redRightText := ""
        if (rightTrimLen > 0) {
            ; Add spaces for the beginning portion
            Loop (totalLen - rightTrimLen) {
                redRightText .= " "
            }
            ; Add right-trimmed chars in red
            redRightText .= SubStr(deltaStr, totalLen - rightTrimLen + 1)
        } else {
            ; All spaces if nothing trimmed from right
            Loop totalLen {
                redRightText .= " "
            }
        }
        
        ; Update all three controls (with monospaced font, they align perfectly)
        UI.Controls["DeltaStringBlue"].Value := blueText
        UI.Controls["DeltaStringRedLeft"].Value := redLeftText
        UI.Controls["DeltaStringRedRight"].Value := redRightText
    }
    
    ; Shows or hides the control pane controls
    static ShowHideControlPane(visible := false) {
        for ctrl in UI.GetControlPaneControls()
            ctrl.Visible := visible
            
        State.ControlPaneOpen := visible
    }

    ; Options Reference pane (right of the form)
    static ShowHideOptionsPane(visible := false) {
        for ctrl in UI.GetOptionsPaneControls()
            ctrl.Visible := visible
        State.OptionsPaneOpen := visible
        if !visible
            this.ShowHideSideControlPane(false) ; its toggle just went away with the pane
    }

    ; Control Panel copy under the Options Reference pane.
    static ShowHideSideControlPane(visible := false) {
        for ctrl in UI.Controls["SideCPButtons"]
            ctrl.Visible := visible
        State.SideCPOpen := visible
    }

    ; The two Control Panels hold the same buttons, so only one is open at a time:
    ; opening this one closes the one under the form (and Shift+Exam closes this one).
    ; The Exam pane can stay open beside it -- that is what the side copy is for.
    static ToggleSideControlPane() {
        if !State.SideCPOpen && State.ControlPaneOpen {
            this.ShowHideControlPane(false)
            UI.Controls["ExamButton"].Text := "E&xam"
        }
        this.ShowHideSideControlPane(!State.SideCPOpen)
        UI.MainForm.Show(WindowPos.Keep())
    }

    static ToggleOptionsPane() {
        this.ShowHideOptionsPane(!State.OptionsPaneOpen)
        UI.MainForm.Show(WindowPos.Keep())
    }

    ; Key for one option combination: four 0/1 flags -- f() (B0X), *, ?, case-sensitive (C).
    ; The nine Options Reference radios are filed under their key, and SyncOptionsUI()
    ; builds the same key from the Options box to find which radio to tick.
    static OptionsKey(isFunc, star, q, cs) {
        return Format("{}{}{}{}", isFunc ? 1 : 0, star ? 1 : 0, q ? 1 : 0, cs ? 1 : 0)
    }

    ; Called by the Options Reference radios: set the Options box and the f() checkbox.
    ; Options this pane does not manage (SI, K10, T, ...) are kept; B0, X, *, ? and C are
    ; replaced by the chosen combination.
    static SetOption(opts, useFunc) {
        edit := UI.Controls["OptionsEdit"]
        edit.Text := opts Trim(RegExReplace(edit.Text, "i)B0|[X*?]|C(?![01])"))
        this.SyncOptionsUI()                 ; f() box, Log/Paste, Exam radios, this pane's radios
        if !useFunc {
            UI.Controls["LogCheck"].Value   := 0
            UI.Controls["PasteCheck"].Value := 0
        }
        if State.ExamPaneOpen
            this.FilterWordLists()           ; same as clicking an Exam radio
    }

    ; The Options box is the source of truth.  This reads it and brings every other
    ; control that mirrors part of it into line:
    ;   - the Function checkbox (B0 + X present),
    ;   - the three Exam radios (* / ? / *?),
    ;   - the nine Options Reference radios (f(), *, ?, C).
    ; It only ever sets Value on those controls -- never the Options text, never a
    ; word-list filter -- so it cannot loop and is cheap enough to run per keystroke.
    ; Returns true when the * / ? mode changed since the last call.
    static LastWildMode := ""
    static SyncOptionsUI() {
        if !UI.Controls.Has("OptionsRadios")
            return false                     ; Options pane not built yet (early in UI.Init)
        opts   := UI.Controls["OptionsEdit"].Text
        isFunc := InStr(opts, "B0") && InStr(opts, "X")
        star   := InStr(opts, "*")
        q      := InStr(opts, "?")
        cs     := RegExMatch(opts, "i)C(?![01])")   ; C1 / C0 are the case-conform modes, not case-sensitive
        
        ; Function checkbox.  On a real change, Log/Paste follow like they do when the
        ; box is clicked (see OnFunctionCheckClick).
        wasFunc := UI.Controls["FunctionCheck"].Value
        UI.Controls["FunctionCheck"].Value := isFunc ? 1 : 0
        nowFunc := isFunc ? 1 : 0
        if nowFunc != wasFunc {
            if nowFunc
                UIActions.ApplyLogPasteDefaults(UIActions.IsBpEntry())
            else {
                UI.Controls["LogCheck"].Value   := 0
                UI.Controls["PasteCheck"].Value := 0
            }
        }
        
        ; Exam pane radios.  Unticked first, so exactly one (or none) ends up ticked.
        UI.Controls["BeginningRadio"].Value := 0
        UI.Controls["MiddleRadio"].Value    := 0
        UI.Controls["EndingRadio"].Value    := 0
        if star && q
            UI.Controls["MiddleRadio"].Value := 1
        else if star
            UI.Controls["BeginningRadio"].Value := 1
        else if q
            UI.Controls["EndingRadio"].Value := 1
        
        ; Options Reference radios.  A combination with no radio (e.g. "*" without f())
        ; leaves all nine unticked.
        for key, radio in UI.Controls["OptionsRadios"]
            radio.Value := 0
        key := this.OptionsKey(isFunc, star, q, cs)
        if UI.Controls["OptionsRadios"].Has(key)
            UI.Controls["OptionsRadios"][key].Value := 1
        
        mode := (star ? "*" : "") (q ? "?" : "")
        changed := (mode !== this.LastWildMode)
        this.LastWildMode := mode
        return changed
    }

    ; Change event of the Options box (typing, or the script setting its text).
    static OnOptionsEditChanged() {
        changed := this.SyncOptionsUI()
        ; Typing * or ? with the Exam pane open: re-filter the word lists once the typing
        ; pauses.  Only while the box has focus, so loading a hotstring (which also sets
        ; the box) does not trigger an extra pass over the word list.
        if changed && State.ExamPaneOpen && UI.Controls["OptionsEdit"].Focused {
            static refilter := ObjBindMethod(UIActions, "FilterWordLists")
            SetTimer(refilter, -300)         ; re-arming restarts the delay
        }
    }
    
    ; Toggle form size between normal and large
    static ToggleSize() {
        if UI.Controls["SizeToggle"].Text = "Make Bigger" {
            UI.Controls["SizeToggle"].Text := "Make Smaller"
            
            ; If exam pane is open, close it first
            if UI.Controls["ExamButton"].Text = "&Done" {
                this.ShowHideExamPane(false)
                this.ShowHideControlPane(false)
                State.ExamPaneOpen := 0
                State.ControlPaneOpen := 0
                UI.Controls["ExamButton"].Text := "E&xam"
            }
            
            State.FormBig := 1
            UI.Resize(true)
        }
        else if UI.Controls["SizeToggle"].Text = "Make Smaller" {
            UI.Controls["SizeToggle"].Text := "Make Bigger"
            State.FormBig := 0
            UI.Resize(false)
        }
        
        UI.MainForm.Show(WindowPos.Keep())
    }
    
    ; Toggle symbol display in replacement text
    static ToggleSymbols() {
        if UI.Controls["SymbolToggle"].Text = "Show Symbols" {
            UI.Controls["SymbolToggle"].Text := "Hide Symbols"
            
            replaceText := UI.Controls["ReplacementEdit"].Text
            
            ; Replace newlines, spaces, and tabs with symbols
            replaceText := StrReplace(StrReplace(replaceText, "`r`n", "`n"), "`n", Config.PilcrowSymbol . "`n")
            replaceText := StrReplace(replaceText, A_Space, Config.DotSymbol)
            replaceText := StrReplace(replaceText, A_Tab, Config.TabSymbol)
            
            UI.Controls["ReplacementEdit"].Value := replaceText
            UI.Controls["ReplacementEdit"].Opt("+Readonly")
            UI.Controls["AppendButton"].Enabled := false
            UI.Controls["WrapToggle"].Enabled := false
            
            State.SymbolsVisible := 1
        }
        else if UI.Controls["SymbolToggle"].Text = "Hide Symbols" {
            UI.Controls["SymbolToggle"].Text := "Show Symbols"
            
            replaceText := UI.Controls["ReplacementEdit"].Text
            
            ; Replace symbols with actual characters
            replaceText := StrReplace(replaceText, Config.PilcrowSymbol . "`r", "`r")
            replaceText := StrReplace(replaceText, Config.DotSymbol, A_Space)
            replaceText := StrReplace(replaceText, Config.TabSymbol, A_Tab)
            
            UI.Controls["ReplacementEdit"].Value := replaceText
            UI.Controls["ReplacementEdit"].Opt("-Readonly")
            UI.Controls["AppendButton"].Enabled := true
            UI.Controls["WrapToggle"].Enabled := true
            
            State.SymbolsVisible := 0
        }
    }
    
    ; Update the Unwrap/Wrap button text based on current replacement text
    static UpdateToggleButtonText() {
        if !UI.Controls.Has("WrapToggle") {
            return
        }
        
        replacementText := UI.Controls["ReplacementEdit"].Value
        buttonControl := UI.Controls["WrapToggle"]
        
        ; Has actual newlines  => button offers "Wrap" (convert to `n)
        ; No actual newlines   => button offers "Unwrap" (convert `n back to newlines, or no-op)
        if (InStr(replacementText, "`n"))
            buttonControl.Text := "Wrap"
        else
            buttonControl.Text := "Unwrap"
    }
    
    ; Toggle between actual newlines and literal `n representation
    static ToggleNewlineFormat() {
        replacementText := UI.Controls["ReplacementEdit"].Value
        buttonControl := UI.Controls["WrapToggle"]
        
        if (InStr(replacementText, "`n")) {
            ; Has actual newlines, convert to literal `n representation
            replacementText := StrReplace(replacementText, "`r`n", "``n")  
            replacementText := StrReplace(replacementText, "`r", "``n")     
            replacementText := StrReplace(replacementText, "`n", "``n")
            buttonControl.Text := "Wrap"
        } 
        else if (InStr(replacementText, "``n")) {
            ; Has literal `n, convert to actual newlines
            replacementText := StrReplace(replacementText, "``n", "`n")
            buttonControl.Text := "Unwrap"
        }
        
        UI.Controls["ReplacementEdit"].Value := replacementText
    }
    
    ; Initialize button text based on current replacement text content
    static InitializeToggleButtonText() {
        if !UI.Controls.Has("WrapToggle") {
            return
        }
        
        replacementText := UI.Controls["ReplacementEdit"].Value
        buttonControl := UI.Controls["WrapToggle"]
        
        if (InStr(replacementText, "`n")) {
            buttonControl.Text := "Unwrap"
        } else if (InStr(replacementText, "``n")) {
            buttonControl.Text := "Wrap"
        } else {
            buttonControl.Text := "Unwrap"
        }
    }
    
    ; Handle changes to the trigger text
    static OnTriggerChanged() {
        newTrigger := UI.Controls["TriggerEdit"].Text
        
        ; Only process add-a-letter functionality if Exam pane is open
        if (State.ExamPaneOpen && State.TrigNeedle_Orig != "" && newTrigger != "") {
            ; Check if exactly one letter was added (length increased by exactly 1)
            if (StrLen(newTrigger) == StrLen(State.TrigNeedle_Orig) + 1) {
                ; Check if letter was added on the left
                if (State.TrigNeedle_Orig == SubStr(newTrigger, 2)) {
                    State.TriggerHistory.Push(UI.Controls["TriggerEdit"].Text)
                    State.ReplacementHistory.Push(UI.Controls["ReplacementEdit"].Text)
                    
                    ; Add same character to left of replacement
                    UI.Controls["ReplacementEdit"].Value := SubStr(newTrigger, 1, 1) UI.Controls["ReplacementEdit"].Text
                    UI.Controls["UndoButton"].Enabled := true
                    Debug("Letter added to left: " SubStr(newTrigger, 1, 1))
                }
                ; Check if letter was added on the right
                else if (State.TrigNeedle_Orig == SubStr(newTrigger, 1, StrLen(newTrigger) - 1)) {
                    State.TriggerHistory.Push(UI.Controls["TriggerEdit"].Text)
                    State.ReplacementHistory.Push(UI.Controls["ReplacementEdit"].Text)
                    
                    ; Add same character to right of replacement
                    UI.Controls["ReplacementEdit"].Text := UI.Controls["ReplacementEdit"].Text SubStr(newTrigger, -1)
                    UI.Controls["UndoButton"].Enabled := true
                    Debug("Letter added to right: " SubStr(newTrigger, -1))
                }
            }
            
            ; Update original value to keep in sync
            State.TrigNeedle_Orig := newTrigger
        } else if (State.ExamPaneOpen) {
            ; If the Exam pane is open but conditions aren't right for add-a-letter,
            ; just update the original value
            State.TrigNeedle_Orig := newTrigger
        }
        
        ; Always filter word lists when trigger changes
        this.FilterWordLists()
    }
            
    ; Update the function checkbox status based on options
    static FormAsFunction() {
        if UI.Controls["FunctionCheck"].Value = 1 {
            options := UI.Controls["OptionsEdit"].Text
            UI.Controls["OptionsEdit"].Text := "B0X" StrReplace(StrReplace(options, "B0", ""), "X", "")
            if Config.BeepOnFunctionCheck
                SoundBeep(700, 200)
        }
        else {
            options := UI.Controls["OptionsEdit"].Text
            UI.Controls["OptionsEdit"].Text := StrReplace(StrReplace(options, "B0", ""), "X", "")
            if Config.BeepOnFunctionCheck
                SoundBeep(900, 200)
        }
        this.SyncOptionsUI()   ; keep the Options Reference radios in step
    }

    ; Handle Function checkbox click — if unchecked, clear Paste and Log too
    static OnFunctionCheckClick() {
        if UI.Controls["FunctionCheck"].Value = 0 {
            UI.Controls["PasteCheck"].Value := 0
            UI.Controls["LogCheck"].Value   := 0
        } else
            this.ApplyLogPasteDefaults(this.IsBpEntry()) ; per [HotstringHelper] Ac/BpLogByDefault.  (Log used to stay unticked here, so an empty-clipboard form wrote f(r, 0) rules that never log.)
        this.FormAsFunction()
    }

    ; Pre-ticks Log and Paste for a NEW entry, from AcLogByDefault / AcPasteByDefault or
    ; BpLogByDefault / BpPasteByDefault.  Both need f(), so both stay unticked when the
    ; Function box is.  Call it after setting the Function box.  (An existing rule loaded
    ; from the clipboard keeps its own Log/Paste instead -- see the hsRegex parse.)
    static ApplyLogPasteDefaults(isBP) {
        isFunc := UI.Controls["FunctionCheck"].Value
        UI.Controls["LogCheck"].Value   := isFunc && (isBP ? Config.BpLogByDefault   : Config.AcLogByDefault)   ? 1 : 0
        UI.Controls["PasteCheck"].Value := isFunc && (isBP ? Config.BpPasteByDefault : Config.AcPasteByDefault) ? 1 : 0
    }
    ; Is the form currently a boilerplate entry?  The AC/BP radios decide when they are
    ; in use and one is picked; otherwise the AC/BP guess made when HH opened.
    static IsBpEntry() {
        if Config.SeparateLibForBoilerplates && State.LibrarySelection != ""
            return State.LibrarySelection = "BP"
        return State.IsBoilerplate
    }

    ; Handle Paste or Log checkbox click — if either checked, ensure Function is checked too
    static OnPasteLogCheckClick() {
        if UI.Controls["PasteCheck"].Value = 1 || UI.Controls["LogCheck"].Value = 1 {
            if UI.Controls["FunctionCheck"].Value = 0 {
                UI.Controls["FunctionCheck"].Value := 1
                this.FormAsFunction()
            }
        }
    }
    
    ; Set form font size to large
    static SetLargeFont() {
        UI.Controls["OptionsEdit"].SetFont(Config.LargeFontSize)
        UI.Controls["TriggerEdit"].SetFont(Config.LargeFontSize)
        UI.Controls["ReplacementEdit"].SetFont(Config.LargeFontSize)
    }
    
    ; Set form font size to normal
    static SetNormalFont() {
        UI.Controls["OptionsEdit"].SetFont(Config.DefaultFontSize)
        UI.Controls["TriggerEdit"].SetFont(Config.DefaultFontSize)
        UI.Controls["ReplacementEdit"].SetFont(Config.DefaultFontSize)
    }
    
    ; Trim one character from the left of trigger and replacement
    static TrimLeft() {
        ; If this is the first trim, seed the originals so RestartFromOriginal() can reset to them
        if State.OrigTrigger = "" && State.OrigReplacement = "" {
            State.OrigTrigger := UI.Controls["TriggerEdit"].Value
            State.OrigReplacement := UI.Controls["ReplacementEdit"].Value
        }
        
        ; Save current state for undo
        State.TriggerHistory.Push(UI.Controls["TriggerEdit"].Value)
        State.ReplacementHistory.Push(UI.Controls["ReplacementEdit"].Value)
        
        ; Track trim counts for undo (NEW)
        State.DeltaTrimHistory.Push({left: State.DeltaTrimLeft, right: State.DeltaTrimRight})
        
        ; Remove first character from trigger and replacement
        UI.Controls["TriggerEdit"].Value := SubStr(UI.Controls["TriggerEdit"].Value, 2)
        UI.Controls["ReplacementEdit"].Value := SubStr(UI.Controls["ReplacementEdit"].Value, 2)
        
        ; Update original trigger value to prevent add-a-letter from triggering
        State.TrigNeedle_Orig := UI.Controls["TriggerEdit"].Value
        
        ; Increment left trim count and update display (NEW)
        State.DeltaTrimLeft++
        UIActions.UpdateDeltaStringDisplay()
        
        UI.Controls["UndoButton"].Enabled := true
        this.FilterWordLists()
    }

    ; Trim one character from the right of trigger and replacement
    static TrimRight() {
        ; If this is the first trim, seed the originals so RestartFromOriginal() can reset to them
        if State.OrigTrigger = "" && State.OrigReplacement = "" {
            State.OrigTrigger := UI.Controls["TriggerEdit"].Value
            State.OrigReplacement := UI.Controls["ReplacementEdit"].Value
        }
        
        ; Save current state for undo
        State.TriggerHistory.Push(UI.Controls["TriggerEdit"].Value)
        State.ReplacementHistory.Push(UI.Controls["ReplacementEdit"].Value)
        
        ; Track trim counts for undo (NEW)
        State.DeltaTrimHistory.Push({left: State.DeltaTrimLeft, right: State.DeltaTrimRight})
        
        ; Remove last character from trigger and replacement
        triggerText := UI.Controls["TriggerEdit"].Value
        replacementText := UI.Controls["ReplacementEdit"].Value
        
        UI.Controls["TriggerEdit"].Value := SubStr(triggerText, 1, StrLen(triggerText) - 1)
        UI.Controls["ReplacementEdit"].Value := SubStr(replacementText, 1, StrLen(replacementText) - 1)
        
        ; Update original trigger value to prevent add-a-letter from triggering
        State.TrigNeedle_Orig := UI.Controls["TriggerEdit"].Value
        
        ; Increment right trim count and update display (NEW)
        State.DeltaTrimRight++
        UIActions.UpdateDeltaStringDisplay()
        
        UI.Controls["UndoButton"].Enabled := true
        this.FilterWordLists()
    }
    
    ; Undo the last edit operation
    static Undo() {
        if State.TriggerHistory.Length > 0 && State.ReplacementHistory.Length > 0 {
            UI.Controls["TriggerEdit"].Value := State.TriggerHistory.Pop()
            UI.Controls["ReplacementEdit"].Value := State.ReplacementHistory.Pop()
            
            ; Restore trim counts from history (NEW)
            if State.DeltaTrimHistory.Length > 0 {
                trimState := State.DeltaTrimHistory.Pop()
                State.DeltaTrimLeft := trimState.left
                State.DeltaTrimRight := trimState.right
                UIActions.UpdateDeltaStringDisplay()
            }
            
            this.FilterWordLists()
        }
        else {
            UI.Controls["UndoButton"].Enabled := false
        }
    }
    
    ; Reset to the original trigger and replacement
    static RestartFromOriginal() {
        if !State.OrigTrigger && !State.OrigReplacement {
            ToolTip("Can't restart. Nothing in memory.")
            SetTimer () => ToolTip(), -2000
        }
        else {
            UI.Controls["TriggerEdit"].Value := State.OrigTrigger
            UI.Controls["ReplacementEdit"].Value := State.OrigReplacement
            
            UI.Controls["UndoButton"].Enabled := false
            State.TriggerHistory := []
            State.ReplacementHistory := []
            
            ; Reset DeltaString trim counts (NEW)
            State.DeltaTrimLeft := 0
            State.DeltaTrimRight := 0
            State.DeltaTrimHistory := []
            UIActions.UpdateDeltaStringDisplay()
            
            this.FilterWordLists()
        }
    }
    
    ; Clear all radio buttons and update options accordingly
    static ClearRadioButtons() {
        UI.Controls["BeginningRadio"].Value := 0
        UI.Controls["MiddleRadio"].Value := 0
        UI.Controls["EndingRadio"].Value := 0
        
        options := UI.Controls["OptionsEdit"].Text
        UI.Controls["OptionsEdit"].Text := StrReplace(StrReplace(options, "?", ""), "*", "")
        this.SyncOptionsUI()   ; the Options Reference radios follow the * / ? that just went away
        
        this.FilterWordLists()
    }
    
    ; Filter word lists based on current trigger/replacement and options
    static FilterWordLists(viaExamButton := false) {
        Debug("FilterWordLists called, isLoaded=" WordFrequency.isLoaded ", isLoading=" WordFrequency.isLoading)
        ; Get trigger and replacement text
        triggerText := Trim(UI.Controls["TriggerEdit"].Value)
        if triggerText = ""
            triggerText := " " ; Prevent error if empty
            
        replacementText := Trim(UI.Controls["ReplacementEdit"].Value, "`n`t ")
        if replacementText = ""
            replacementText := " " ; Prevent error if empty
        
        ; Word Finder: "=pattern" or "~letters" in the Replacement box turns the two
        ; word lists into a wildcard search or an anagram finder (class WordFinder).
        ; It runs on a short timer so a fast typist doesn't search on every key, and
        ; it leaves the Options box and the Beg/Mid/End radios alone.
        if WordFinder.IsQuery(replacementText) {
            WordFinder.Schedule()
            return
        }
            
        options := UI.Controls["OptionsEdit"].Text
        
        ; If called via Exam button, update radio buttons based on options
        if viaExamButton {
            if InStr(options, "*") && InStr(options, "?")
                UI.Controls["MiddleRadio"].Value := 1
            else if InStr(options, "*")
                UI.Controls["BeginningRadio"].Value := 1
            else if InStr(options, "?")
                UI.Controls["EndingRadio"].Value := 1
            else {
                UI.Controls["MiddleRadio"].Value := 0
                UI.Controls["BeginningRadio"].Value := 0
                UI.Controls["EndingRadio"].Value := 0
            }
        }
        
        ; --- Word list filter ------------------------------------------------
        ; The word list is held in memory (see class WordList) and searched with
        ; native InStr() calls, instead of reading the 253k-line file from disk on
        ; every keystroke.  Same matches as the old Loop Read version: whole word,
        ; beginning (*), ending (?) or middle (*?), case-insensitive, each word
        ; counted once, results in list order.
        isMiddle    := UI.Controls["MiddleRadio"].Value = 1
        isEnding    := UI.Controls["EndingRadio"].Value = 1
        isBeginning := UI.Controls["BeginningRadio"].Value = 1
        mode := isMiddle ? "mid" : isEnding ? "end" : isBeginning ? "begin" : "whole"
        
        triggerMatches      := 0
        replacementMatches  := 0
        if WordList.Load() {
            triggerFilteredList     := WordList.Filter(triggerText, mode, &triggerMatches)
            replacementFilteredList := WordList.Filter(replacementText, mode, &replacementMatches)
        }
        else {
            triggerFilteredList     := "Comparison`nword list`nnot found"
            replacementFilteredList := "Comparison`nword list`nnot found"
        }
        ; --- End word list filter --------------------------------------------
        
        ; Update options based on radio selection
        if isMiddle {
            if !InStr(options, "*")
                options := options "*"
            if !InStr(options, "?")
                options := options "?"
        }
        else if isEnding {
            if !InStr(options, "?")
                options := options "?"
            options := StrReplace(options, "*")
        }
        else if isBeginning {
            if !InStr(options, "*")
                options := options "*"
            options := StrReplace(options, "?")
        }
        
        ; Assign only on a real change: setting an Edit's text sends the caret back to the
        ; start, which would wreck typing in the Options box when a re-filter fires mid-edit.
        if (options !== UI.Controls["OptionsEdit"].Text) {
            UI.Controls["OptionsEdit"].Text := options
            this.SyncOptionsUI()   ; the Exam radio just changed the options; mirror it
        }
        
        ; Update trigger matches display
        UI.Controls["TriggerMatchesEdit"].Value := triggerFilteredList
        UI.Controls["TriggerMatchLabel"].Text := "Misspells [" triggerMatches "]"

        ; Update trigger label based on matches
        if State.IsBoilerplate {
            ; For boilerplate text, always show "Trigger String"
            UI.Controls["TriggerLabel"].Text := "Trigger String"
            UI.Controls["TriggerLabel"].SetFont(Config.FontColor)
        } else if triggerText = " " || triggerText = "" {
            ; For empty trigger, show "Trigger String" 
            UI.Controls["TriggerLabel"].Text := "Trigger String"
            UI.Controls["TriggerLabel"].SetFont(Config.FontColor)
        } else if triggerMatches > 0 {
            UI.Controls["TriggerLabel"].Text := "Misspells [" triggerMatches "] words"
            UI.Controls["TriggerLabel"].SetFont("c" Config.ValidityDialogRed)
        } else if triggerMatches = 0 {
            UI.Controls["TriggerLabel"].Text := "No Misspellings found."
            UI.Controls["TriggerLabel"].SetFont(Config.FontColor)
        }
        
        ; Update replacement matches display
        UI.Controls["ReplacementMatchesEdit"].Value := replacementFilteredList
        UI.Controls["ReplacementMatchLabel"].Text := "Fixes [" replacementMatches "]"
        
        ; Save match counts to state
        State.TriggerMatches := triggerMatches
        State.ReplacementMatches := replacementMatches

        ; Calculate and display word frequencies
        ; CalculateFrequency() answers right away even before the frequency Map is
        ; built (it searches the raw CSV text instead), so no LoadSync() wait here.
        if (triggerFilteredList != "" && triggerFilteredList != "Comparison`nword list`nnot found") {
            triggerFreq := WordFrequency.CalculateFrequency(triggerFilteredList)
            UI.Controls["TriggerFreqLabel"].Text := "Web Freq [" WordFrequency.FormatFrequency(triggerFreq) "]"
        } else {
            UI.Controls["TriggerFreqLabel"].Text := "Web Freq [0]"
        }

        if (replacementFilteredList != "" && replacementFilteredList != "Comparison`nword list`nnot found") {
            replacementFreq := WordFrequency.CalculateFrequency(replacementFilteredList)
            UI.Controls["ReplacementFreqLabel"].Text := "Web Freq [" WordFrequency.FormatFrequency(replacementFreq) "]"
        } else {
            UI.Controls["ReplacementFreqLabel"].Text := "Web Freq [0]"
        }
    }
    
    ; Examine the words - analyze the differences between trigger and replacement
    static ExamineWords(triggerText, replacementText) {
        Debug("At top of ExamineWords() method")
        ; Use button text as authoritative source (State.FormBig can desync from it).
        ; Do NOT pre-set button text before calling ToggleSize — ToggleSize reads it to decide direction.
        if UI.Controls["SizeToggle"].Text = "Make Smaller" {
            this.ToggleSize()
        }
        UI.MainForm.Show(WindowPos.Keep())
        
        ; Analyze the delta between trigger and replacement
        beginning := ""
        typo := ""
        fix := ""
        ending := ""
        
        ; Store originals
        oTrigger := triggerText
        oReplacement := replacementText
        
        triggerLength := StrLen(triggerText)
        replacementLength := StrLen(replacementText)
        
        ; If trigger and replacement are identical
        if oTrigger = oReplacement {
            deltaString := "[" oTrigger "]"
        }
        else {
            ; Find matching prefix
            i := 1
            while i <= triggerLength && i <= replacementLength 
                  && SubStr(triggerText, i, 1) = SubStr(replacementText, i, 1) {
                beginning .= SubStr(triggerText, i, 1)
                i++
            }
            
            ; Find matching suffix (working backwards)
            j := 0
            while j < triggerLength - i + 1 && j < replacementLength - i + 1 
                  && SubStr(triggerText, triggerLength - j, 1) = SubStr(replacementText, replacementLength - j, 1) {
                ending := SubStr(triggerText, triggerLength - j, 1) . ending
                j++
            }
            
            ; Extract the differing middle parts
            typo := SubStr(triggerText, i, triggerLength - i - j + 1)
            fix := SubStr(replacementText, i, replacementLength - i - j + 1)
            
            deltaString := beginning "[" typo "|" fix "]" ending
        }
        
        ; Initialize DeltaString coloring (NEW)
        State.OrigDeltaString := deltaString
        State.DeltaTrimLeft := 0
        State.DeltaTrimRight := 0
        State.DeltaTrimHistory := []
        
        ; Update all three DeltaString layers (MODIFIED)
        UI.Controls["DeltaStringBlue"].Value := deltaString
        UI.Controls["DeltaStringRedLeft"].Value := ""
        UI.Controls["DeltaStringRedRight"].Value := ""
        
        ; Filter word lists
        this.FilterWordLists(true)
        
        ; Update button status and show exam pane
        if UI.Controls["ExamButton"].Text = "E&xam" {
            UI.Controls["ExamButton"].Text := "&Done"
            
            if State.FormBig {
                UI.Controls["SizeToggle"].Text := "Make Bigger"
                this.ToggleSize()
            }
            
            this.ShowHideExamPane(true)
        }
        Debug("In ExamineWords() method, before second mainForm.show")
        ; Commenting-out the next line does not prevent the form from reappearing.
        UI.MainForm.Show(WindowPos.Keep())
        Debug("At bottom of ExamineWords() method")
    }
    
    ; Handler for the Exam button
    static OnExamButtonClick() {
        ; Handle different exam pane states
        if State.ExamPaneOpen = 0 && State.ControlPaneOpen = 0 && GetKeyState("Shift") {
            ; Shift+Click when both panes closed: open control pane
            this.OnExamButtonRightClick()
        }
        else if State.ExamPaneOpen = 1 && State.ControlPaneOpen = 0 && GetKeyState("Shift") {
            ; Shift+Click when exam pane open: switch to control pane
            this.OnExamButtonRightClick()
        }
        else if State.ExamPaneOpen = 0 && State.ControlPaneOpen = 0 {
            ; Both panes closed: open exam pane
            UI.Controls["ExamButton"].Text := "&Done"
            
            ; Use button text as authoritative source (State.FormBig can desync)
            if UI.Controls["SizeToggle"].Text = "Make Smaller" {
                this.ToggleSize()  ; ToggleSize reads+sets button text itself
            }
            
            State.OrigTrigger := UI.Controls["TriggerEdit"].Text
            State.OrigReplacement := UI.Controls["ReplacementEdit"].Text
            State.TrigNeedle_Orig := UI.Controls["TriggerEdit"].Text  ; Make sure this line is present
            
            this.ExamineWords(State.OrigTrigger, State.OrigReplacement)
            this.FilterWordLists()
            
            this.ShowHideControlPane(false)
            this.ShowHideExamPane(true)
            
            State.ExamPaneOpen := 1
        }
        else {
            ; Close whatever pane is open
            UI.Controls["ExamButton"].Text := "E&xam"
            this.ShowHideControlPane(false)
            this.ShowHideExamPane(false)
            
            State.ExamPaneOpen := 0
            State.ControlPaneOpen := 0
        }
        
        UI.MainForm.Show(WindowPos.Keep())
    }
    
    ; Handler for right-clicking the Exam button (shows control pane)
    static OnExamButtonRightClick() {
        if State.ControlPaneOpen = 1 {
            UI.Controls["ExamButton"].Text := "E&xam"
            this.ShowHideControlPane(false)
            this.ShowHideExamPane(false)
            
            State.ControlPaneOpen := 0
            State.ExamPaneOpen := 0
        }
        else {
            UI.Controls["ExamButton"].Text := "&Done"
            
            if State.FormBig {
                this.ToggleSize()
                UI.Controls["SizeToggle"].Text := "Make Bigger"
            }
            
            this.ShowHideControlPane(true)
            this.ShowHideExamPane(false)
            this.ShowHideSideControlPane(false)
            
            State.ControlPaneOpen := 1
            State.ExamPaneOpen := 0
        }
        
        UI.MainForm.Show(WindowPos.Keep())
    }
    
    ; Handler for the Append button
    static OnAppendButtonClick() {
        options := UI.Controls["OptionsEdit"].Text
        triggerText := UI.Controls["TriggerEdit"].Text
        replacementText := UI.Controls["ReplacementEdit"].Text
        
        ; If Alt is pressed, send to Suggester tool
        if GetKeyState("Alt") {
            this.SendToSuggester(options, triggerText, replacementText)
            return
        }
        
        ; Existing code for Append functionality
        result := Validation.ValidateHotstring(options, triggerText, replacementText)
        
        if !InStr(result.combinedMsg, Config.ValidOkMessage, , , 3) {
            ; Validation issues found, show message
            this.ShowValidityDialog(result.combinedMsg, true)
        }
        else {
            ; No validation issues, append the hotstring
            this.AppendHotstring(options, triggerText, replacementText)
        }
    }
    
	; Handler for the Check button
	static OnCheckButtonClick() {
		; If a Validity Report dialog is already open from a previous Check click,
		; close it (toggle behavior). Use the class-level this.ValidityDialog so the
		; reference matches what ShowValidityDialog stores.
		if WinExist("Validity Report") && IsObject(this.ValidityDialog) {
			try this.ValidityDialog.Destroy()
			return
		}

		; Validate the hotstring and show results
		options := UI.Controls["OptionsEdit"].Text
		triggerText := UI.Controls["TriggerEdit"].Text
		replacementText := UI.Controls["ReplacementEdit"].Text

		result := Validation.ValidateHotstring(options, triggerText, replacementText)
		this.ShowValidityDialog(result.combinedMsg, false)
	}
    

    ; Handler for the Spell button
    static OnSpellButtonClick() {
        replacementText := UI.Controls["ReplacementEdit"].Text
        
        if replacementText = "" {
            acMsgBox.show("Replacement Text not found.", , "4096 icon!")
        }
        else {
            suggestion := Utils.SpellingGrammarSuggestion(replacementText)
            
            if suggestion = "" || suggestion = replacementText {
                acMsgBox.show("No suggestions found.", , "4096 iconi")
            }
            else {
                ; Show suggestion in a custom GUI instead of MsgBox
                Utils.ShowSpellingSuggestionGui(replacementText, suggestion)
            }
        }
    }

    ; Handler for the Look button (dictionary lookup)
    static OnLookButtonClick() {
        if !Utils.ProcessSelectedText((word) => Dictionary.ShowDefinitionGui(word)) {
            AcMsgBox.Show("Please select a word from one of the lists or text boxes:`n`n• Replacement box`n• Misspells list`n• Fixes list`n`nThen click Look again.", "No Selection", 64)
        }
    }
    
    ; Handler for right-clicking the Look button (online dictionary)
    static OnLookButtonRightClick() {
        if !Utils.ProcessSelectedText((word) => Run("https://gcide.gnu.org.ua/?q=" word "&define=Define&strategy=.")) {
            AcMsgBox.Show("Please select a word from one of the lists or text boxes:`n`n• Replacement box`n• Misspells list`n• Fixes list`n`nThen click Look again.", "No Selection", 64)
        }
    }
    
    ; Handler for the Cancel button
    static OnCancelButtonClick() {
        UI.MainForm.Hide()
        
        ; Clear form values
        UI.Controls["OptionsEdit"].Value := ""
        UI.Controls["TriggerEdit"].Value := ""
        UI.Controls["ReplacementEdit"].Value := ""
        UI.Controls["CommentEdit"].Value := ""
        
        ; Reset undo history
        State.TriggerHistory := []
        State.ReplacementHistory := []
        
        ; Restore clipboard
        A_Clipboard := State.ClipboardOld
    }
    
    ; Send current hotstring to Suggester tool
    static SendToSuggester(options, triggerText, replacementText) {
        hotstringFull := ":" options ":" triggerText "::" replacementText
        
        Debug("Sending from HH2 to Suggester: " hotstringFull)
        
        try {
            rootDir := A_ScriptDir "\.."
            suggesterExe := rootDir "\Tools\Suggester.exe"
            suggesterAhk := rootDir "\Tools\Suggester.ahk"
            
            Debug("Looking for Suggester at: " suggesterAhk)
            
            if (!FileExist(suggesterExe) || !FileExist(suggesterAhk)) {
                acMsgBox.show("Error: Suggester tool not found.`n`nNeeds both:`n" suggesterExe "`n" suggesterAhk)
                return
            }
            
            ; Create a temporary file with the hotstring
            tempFile := A_Temp "\ac2_suggester_temp.txt"
            try FileDelete(tempFile)
            FileAppend(hotstringFull, tempFile)
            
            Debug("Created temp file: " tempFile)
            
            ; Run: Suggester.exe "Suggester.ahk" /fromfile "tempfile.txt"
            ; The renamed AutoHotkey.exe needs the script file as first parameter
            cmdLine := '"' suggesterExe '" "' suggesterAhk '" /fromfile "' tempFile '"'
            Debug("Running command: " cmdLine)
            Run(cmdLine)
            
            UI.MainForm.Show()
            
        } catch Error as err {
            LogError("Error launching Suggester tool: " err.Message)
            acMsgBox.show("Error launching Suggester tool: (" err.Number ") " err.Message "`n`nDebug info written to log.")
        }
    }

    ; Open the hotstring library in the editor
    static OpenHotstringLibrary() {
        ; Note: hiding the HH GUI and restoring the clipboard are NOT done here.
        ; Hiding is handled by the button's close/stay config in [ControlButtons] ini section.
        ; Clipboard restore only applies to the normal "select word → fix it" workflow, not here.

        ; With an EditorCmd configured we can land on the last line directly,
        ; which is what the Ctrl+End/Home keystrokes below were emulating.
        if (Config.EditorCmd != "") {
            Utils.OpenFileAtLine(Config.HotstringLibrary, Utils.CountFileLines(Config.HotstringLibrary))
            return
        }

        try {
            Run(Config.EditorPath " " Config.HotstringLibrary)
        }
        catch {
            acMsgBox.show("Cannot run " Config.HotstringLibrary)
            return
        }
        
        counter := 0
        while !WinActive(Config.HotstringLibrary) {
            Sleep(100)
            counter++
            
            if counter > 80 {
                acMsgBox.show("Cannot seem to open Library.`nMaybe an 'admin rights' issue?")
                return
            }
        }
        
        Send("{Ctrl Down}{End}{Ctrl Up}{Home}")  ; Navigate to the bottom
    }
    
	; Create and show validity dialog
	static ShowValidityDialog(message, appendOption) {
		if IsObject(this.ValidityDialog)
			this.ValidityDialog.Destroy()
			
		this.ValidityDialog := Gui(, "Validity Report")
		DpiKeepSize.Watch(this.ValidityDialog)   ; keep its size across monitors with different scales
		this.ValidityDialog.BackColor := Config.FormColor
		
		; Set font
		this.ValidityDialog.SetFont("s11 " Config.FontColor)
		titleText := this.ValidityDialog.Add("Text", "", "For proposed new item:")
		titleText.Focus()
		
		; Display the proposed hotstring.  If it is short and single-line, auto-size
		; (no explicit w/h) so the dialog isn't unnecessarily wide.  If it is long or
		; multiline, use a fixed-height scrollable Edit so buttons are never pushed off-screen.
		this.ValidityDialog.SetFont(Config.LargeFontSize)
		replacementText := UI.Controls["ReplacementEdit"].Text
		proposedHS := ":" UI.Controls["OptionsEdit"].Text ":" UI.Controls["TriggerEdit"].Text "::" replacementText
		proposedIsLong := (StrLen(proposedHS) > 140) || InStr(proposedHS, "`n")
		if proposedIsLong
			this.ValidityDialog.Add("Edit", "xs yp+22 w600 h64 ReadOnly -E0x200 Background" Config.FormColor, proposedHS)
		else
			this.ValidityDialog.Add("Edit", "xs yp+22 ReadOnly -E0x200 Background" Config.FormColor, proposedHS)
		
		; If not append option, add section header
		this.ValidityDialog.SetFont("s11")
		if !appendOption
			this.ValidityDialog.Add("Text", "", "===Validation Check Results===")
			
		; Split message into sections
		this.ValidityDialog.SetFont(Config.LargeFontSize)
		messageItems := StrSplit(message, "*|*")
		
		; Collect the flagged conflicts BEFORE the message gets truncated below,
		; so the count is accurate even when the display is clipped.
		conflictTargets := this._ParseConflictTargets(messageItems.Length >= 2 ? messageItems[2] : "")
		
		; Limit long messages
		if InStr(messageItems[2], "`n", , , 10)
			messageItems[2] := SubStr(messageItems[2], 1, InStr(messageItems[2], "`n", , , 10)) "`n## Too many conflicts to show in form ##"
			
		; Add message sections
		editSharedSettings := " -VScroll ReadOnly -E0x200 Background" Config.FormColor
		this.ValidityDialog.Add("Edit", (InStr(messageItems[1], Config.ValidOkMessage) ? Config.ValidityDialogGreen : Config.ValidityDialogRed) editSharedSettings, messageItems[1])
		triggerEditBox := this.ValidityDialog.Add("Edit", (StrLen(messageItems[2]) > 104 ? " w600 " : " ") (InStr(messageItems[2], Config.ValidOkMessage) ? Config.ValidityDialogGreen : Config.ValidityDialogRed) editSharedSettings, messageItems[2])
		this.ValidityDialog.Add("Edit", (StrLen(messageItems[3]) > 104 ? " w600 " : " ") (InStr(messageItems[3], Config.ValidOkMessage) ? Config.ValidityDialogGreen : Config.ValidityDialogRed) editSharedSettings, messageItems[3])
		
		; Add buttons — created left-to-right so arrow key navigation matches visual order.
		; appendButton is only created when needed (a hidden control still occupies tab order).
		this.ValidityDialog.SetFont("s11 " Config.FontColor)
		
		; "Append to No-Sort Section" is offered when the new item is only blocked by shorter
		; AC items above it, and a re-check at the no-sort position came back clean.
		; "Append + Move Longer to No-Sort" is offered when the new item works now, but only
		; while a longer AC item stays above it (e.g. new :?:amil:: under :?:eamil::), so
		; sorting the new item into the Main List could block the longer one.
		plan := Validation.NoSortPlan
		movePlan := Validation.MoveLongerPlan
		extras := []
		if IsObject(plan)
			extras.Push(["Append to No-Sort Section", (*) => this._OnNoSortAppendClick(plan)])
		if IsObject(movePlan)
			extras.Push(["Append + Move Longer to No-Sort", (*) => this._OnMoveLongerAppendClick(movePlan)])
		if appendOption {
			appendButton := this.ValidityDialog.Add("Button",, "Append Anyway")
			appendButton.OnEvent("Click", (*) => (this.AppendHotstring(UI.Controls["OptionsEdit"].Text, UI.Controls["TriggerEdit"].Text, UI.Controls["ReplacementEdit"].Text), this.ValidityDialog.Destroy()))
			for b in extras
				this.ValidityDialog.Add("Button", "x+5", b[1]).OnEvent("Click", b[2])
			closeButton := this.ValidityDialog.Add("Button", "x+5 Default", "Close")
		} else {
			for i, b in extras
				this.ValidityDialog.Add("Button", (i > 1 ? "x+5" : ""), b[1]).OnEvent("Click", b[2])
			closeButton := this.ValidityDialog.Add("Button", (extras.Length ? "x+5 " : "") "Default", "Close")
		}
		closeButton.OnEvent("Click", (*) => this.ValidityDialog.Destroy())
		
		; Add lookup button if needed
		if messageItems[4] = 1 {
			; Determine which file to open: AC = HotstringLibrary, BP = BoilerplateHotstringLibrary, DI = DiacriticHotstringLibrary
			lookupSource := (messageItems.Length >= 5) ? messageItems[5] : "AC"
			lookupFile := Config.LibraryForSource(lookupSource)

			; The button defaults to the FIRST conflict listed, so a plain click always
			; goes somewhere useful. Selecting a line number or some hotstring text in
			; the conflicts box overrides that -- see _OnLookupButtonClick().
			defaultTarget := (conflictTargets.Length > 0) ? conflictTargets[1] : ""
			lookupButton := this.ValidityDialog.Add("Button", "x+12", this._LookupButtonLabel(conflictTargets))
			lookupButton.OnEvent("Click", (*) => this._OnLookupButtonClick(triggerEditBox, lookupFile, defaultTarget))
			triggerEditBox.OnEvent("Focus", (*) => State.CurrentEdit := triggerEditBox)
		}
		
		; Show dialog centered, then explicitly focus closeButton so Windows correctly
		; tracks the default-button state for arrow key navigation from the start.
		this.ValidityDialog.Show("yCenter x" (A_ScreenWidth / 2))
		WinSetAlwaysontop(1, "A")
		this.ValidityDialog.OnEvent("Escape", (*) => this.ValidityDialog.Destroy())
		closeButton.Focus()
	}

	; "Append to No-Sort Section" button.  The plan was made for the form as it was when
	; it was checked, so refuse if the hotstring has been edited since then.
	static _OnNoSortAppendClick(plan) {
		options := UI.Controls["OptionsEdit"].Text
		triggerText := UI.Controls["TriggerEdit"].Text
		replacementText := UI.Controls["ReplacementEdit"].Text
		if (Validation.PlanKey(options, triggerText, replacementText) != plan.key) {
			AcMsgBox.Show("The hotstring was changed after it was checked.`n`nPlease click Check again.", "Append to No-Sort Section", 48)
			return
		}
		this.AppendHotstring(options, triggerText, replacementText, plan)
		try this.ValidityDialog.Destroy()
	}

	; Writes the finished hotstring text into the AC library just above line plan.anchor
	; (the bottom of the no-sort section, or directly above a shorter blocking item that
	; is itself in the no-sort section).  Keeps the file's BOM and line endings.
	; Returns false (after telling the user) if it couldn't.
	static _InsertInNoSort(wholeString, plan) {
		path := Config.HotstringLibrary
		title := "Append to No-Sort Section"
		try {
			buf := FileRead(path, "RAW m3")
			hasBom := (buf.Size >= 3) && (NumGet(buf, 0, "UChar") = 0xEF) && (NumGet(buf, 1, "UChar") = 0xBB) && (NumGet(buf, 2, "UChar") = 0xBF)
			lines := StrSplit(FileRead(path, "UTF-8"), "`n")
		} catch as err {
			AcMsgBox.Show("Couldn't read " path ":`n" err.Message, title, 16)
			return false
		}
		idx := plan.anchor
		if (idx > lines.Length) || (RTrim(lines[idx], "`r") !== plan.anchorText) {
			AcMsgBox.Show(path " changed after the check, so the insert point may have moved.`n`nPlease click Check again.", title, 48)
			return false
		}
		eol := InStr(lines[1], "`r") ? "`r" : ""   ; the `n is added when joining
		newLines := StrSplit(StrReplace(wholeString, "`r`n", "`n"), "`n")
		out := ""
		for n, raw in lines {
			if (n = idx) {
				for nl in newLines
					out .= nl eol "`n"
			}
			out .= raw (n < lines.Length ? "`n" : "")
		}
		return this._WriteLibrary(path, out, hasBom, title)
	}

	; "Append + Move Longer to No-Sort" button: moves the longer existing item(s) into the
	; no-sort section, then appends the new item at the bottom as usual (live, no reload:
	; the longer items were loaded at startup, so they still win the tie at runtime).
	static _OnMoveLongerAppendClick(movePlan) {
		options := UI.Controls["OptionsEdit"].Text
		triggerText := UI.Controls["TriggerEdit"].Text
		replacementText := UI.Controls["ReplacementEdit"].Text
		if (Validation.PlanKey(options, triggerText, replacementText) != movePlan.key) {
			AcMsgBox.Show("The hotstring was changed after it was checked.`n`nPlease click Check again.", "Append + Move Longer to No-Sort", 48)
			return
		}
		if !this._MoveLinesToNoSort(movePlan)
			return
		this.AppendHotstring(options, triggerText, replacementText)
		try this.ValidityDialog.Destroy()
	}

	; Moves movePlan.items ({index, text}) from where they are to just above line
	; movePlan.insertAt (the bottom of the no-sort section) in the AC library.
	; Returns false (after telling the user) if it couldn't.
	static _MoveLinesToNoSort(movePlan) {
		path := Config.HotstringLibrary
		title := "Append + Move Longer to No-Sort"
		try {
			buf := FileRead(path, "RAW m3")
			hasBom := (buf.Size >= 3) && (NumGet(buf, 0, "UChar") = 0xEF) && (NumGet(buf, 1, "UChar") = 0xBB) && (NumGet(buf, 2, "UChar") = 0xBF)
			lines := StrSplit(FileRead(path, "UTF-8"), "`n")
		} catch as err {
			AcMsgBox.Show("Couldn't read " path ":`n" err.Message, title, 16)
			return false
		}
		changedMsg := path " changed after the check, so the line numbers may have moved.`n`nPlease click Check again."
		at := movePlan.insertAt
		if (at > lines.Length) || (RTrim(lines[at], "`r") !== movePlan.insertAtText) {
			AcMsgBox.Show(changedMsg, title, 48)
			return false
		}
		removeAt := Map(), moved := []
		for it in movePlan.items {
			if (it.index > lines.Length) || (RTrim(lines[it.index], "`r") !== it.text) {
				AcMsgBox.Show(changedMsg, title, 48)
				return false
			}
			removeAt[it.index] := true
			moved.Push(lines[it.index])
		}
		eol := InStr(lines[1], "`r") ? "`r" : ""
		out := ""
		for n, raw in lines {
			if (n = at) {
				for m in moved
					out .= RTrim(m, "`r") eol "`n"
			}
			if !removeAt.Has(n)
				out .= raw "`n"
		}
		out := SubStr(out, 1, -1)   ; no extra newline at the end of the file
		return this._WriteLibrary(path, out, hasBom, title)
	}

	; Writes a library through a temp file, so a failed write can't leave it half-written.
	static _WriteLibrary(path, text, hasBom, title) {
		tmp := path ".tmp"
		try {
			fh := FileOpen(tmp, "w", hasBom ? "UTF-8" : "UTF-8-RAW")
			fh.Write(text)
			fh.Close()
			FileMove(tmp, path, true)
		} catch as err {
			try FileDelete(tmp)
			AcMsgBox.Show("Couldn't write " path ":`n" err.Message "`n`nThe library was not changed.", title, 16)
			return false
		}
		return true
	}

	; Scan a HOTSTRING BOX validation message for the location tags that
	; Validation._ValidateTriggerString() embeds, and return one
	; { source, lineNum } object per flagged conflict.
	; Two tag shapes exist:  "[line 489]" (single library)
	;                        "[AC line 489]" / "[BP line 489]" (dual library)
	; Repeats of the same file+line collapse to a single target, so a trigger
	; flagged by two different checks still counts as one place to go.
	static _ParseConflictTargets(msgText) {
		targets := []
		seen := Map()
		pos := 1
		while (pos := RegExMatch(msgText, "\[(?:(AC|BP|DI)\h)?line\h+(\d+)\]", &m, pos)) {
			src := (m[1] != "") ? m[1] : "AC"
			key := src ":" m[2]
			if !seen.Has(key) {
				seen[key] := true
				targets.Push({ source: src, lineNum: Integer(m[2]) })
			}
			pos += m.Len
		}
		return targets
	}

	; Button caption for the Look Up button. The line number is baked into the label
	; so it's clear where a plain click will land, and "top:" flags that the message
	; lists more than one place to go.
	static _LookupButtonLabel(conflictTargets) {
		if (conflictTargets.Length = 0)
			return "Look Up"
		first := conflictTargets[1]
		where := Config.MultiLibActive() ? first.source " line " first.lineNum : "line " first.lineNum
		return (conflictTargets.Length > 1) ? "Look Up (top: " where ")" : "Look Up (" where ")"
	}

	; Look Up click handler.
	; Priority order:
	;   1. Text the user selected in the conflicts box -- this is how a conflict
	;      other than the first one gets chosen.
	;   2. The first conflict listed, so a plain click needs no setup at all.
	;   3. Nothing to go on (no line tags at all) -- explain rather than sit silent.
	; The selection is only honored when it came from the conflicts box itself;
	; otherwise a stale selection left over in a main-form edit box could hijack
	; the jump.
	static _OnLookupButtonClick(editControl, lookupFile, defaultTarget := "") {
		selectionIsOurs := false
		if IsObject(State.CurrentEdit) && IsObject(editControl)
			selectionIsOurs := (State.CurrentEdit.Hwnd = editControl.Hwnd)

		if selectionIsOurs && Utils.ProcessSelectedText((text) => Utils.LookupSelectedText(text, editControl, lookupFile))
			return

		if IsObject(defaultTarget) {
			targetFile := Config.LibraryForSource(defaultTarget.source)
			Utils.OpenFileAtLine(targetFile, defaultTarget.lineNum)
			return
		}

		AcMsgBox.Show("No line number was found in the conflict message.`n`nIn the middle box, select part of the hotstring you want to see, then click Look Up again.", "Nothing To Look Up", 64)
	}
		
    ; Construct and append hotstring to library.
    ; noSortPlan (from Validation.NoSortPlan): insert into the no-sort section of the AC
    ; library instead of appending at the bottom, then reload (see RegisterHotstringLive).
    static AppendHotstring(options, triggerText, replacementText, noSortPlan := 0) {
        wholeString := ""
        commentText := ""
        autoComment := ""
        
        ; Get comment text from form
        commentInput := UI.Controls["CommentEdit"].Text

        ; Generate auto-comment about fixes and misspellings if enabled and this is an AC item
        isBpItem := Config.SeparateLibForBoilerplates && UI.Controls.Has("BPRadio") && UI.Controls["BPRadio"].Value = 1
        if Config.AutoCommentWithFreqAndStats = 1 && !isBpItem {
            ; (CalculateFrequency works before the frequency Map is ready -- no wait here)
            ; Calculate web frequency for replacement matches
            replacementFreq := 0
            if UI.Controls["ReplacementMatchesEdit"].Value != "" {
                replacementFreq := WordFrequency.CalculateFrequency(UI.Controls["ReplacementMatchesEdit"].Value)
            }
            
            ; Format frequency in millions with 2 decimal places
            formattedFreq := WordFrequency.FormatFrequency(replacementFreq)
            
            ; Get content from the TriggerMatchesEdit box and properly trim whitespace
            triggerMatchesContent := Trim(UI.Controls["TriggerMatchesEdit"].Value, " `t`n`r")
            
            ; Count the number of words in the edit box
            wordCount := 0
            if (triggerMatchesContent != "") {
                ; Split by newlines and count non-empty lines
                Loop Parse, triggerMatchesContent, "`n", "`r" {
                    trimmedLine := Trim(A_LoopField, " `t")
                    if (trimmedLine != "")
                        wordCount++
                }
            }
            
            ; Build misspellsText based on TriggerMatchesEdit content
            if wordCount > 3 {
                misspellsText := ", but misspells " wordCount " words !!! "
            }
            else if wordCount > 0 {
                ; For 3 or fewer words, collect and format them explicitly
                wordList := ""
                Loop Parse, triggerMatchesContent, "`n", "`r" {
                    trimmedLine := Trim(A_LoopField, " `t")
                    if (trimmedLine != "")
                        wordList .= trimmedLine " (), "
                }
                ; Remove trailing ", " and add period
                misspellsText := SubStr(wordList, 1, -2) ". "
                misspellsText := ", but misspells " misspellsText
            }
            else {
                misspellsText := ""
            }
            
            ; Create the complete auto-comment with web frequency
            If (formattedFreq != 0.00)
                autoComment := "Web Freq " formattedFreq " | Fixes " State.ReplacementMatches " words " misspellsText
            else
                autoComment := "Fixes " State.ReplacementMatches " words " misspellsText

            autoComment := StrReplace(autoComment, "Fixes 1 words ", "Fixes 1 word ")
            ; "Fixes 0 words" has two causes.  A phrase replacement ("want to",
            ; "today's") can't match a single word in the list -- that is the
            ; grammar-item case and gets relabelled.  A ONE-WORD replacement that
            ; matches nothing means the replacement itself is misspelled, and
            ; relabelling it too is how f("neighboo") sat in the library looking
            ; healthy.  Flag that case instead.
            if InStr(autoComment, "Fixes 0 words ") {
                if RegExMatch(Trim(replacementText, " `t`r`n"), "^[A-Za-z]+$")
                    autoComment := StrReplace(autoComment, "Fixes 0 words ", "Fixes 0 words !!! CHECK REPLACEMENT - it matches no real word ")
                else
                    autoComment := StrReplace(autoComment, "Fixes 0 words ", "Fixes 1 word ") ; <--- catches grammar items
            }
        }
        
        ; Add function part if needed. Combine the parts into a single- or multi-line hotstring.
        if UI.Controls["FunctionCheck"].Value = 1 {
            ; Function format — supports both single-line and multiline (paste path)
            pasteVal := UI.Controls["PasteCheck"].Value
            logVal   := UI.Controls["LogCheck"].Value

            ; Build extra params string — omit trailing defaults to keep output tidy
            ; Param order: f(replace, log, paste) — log=1 and paste=0 are defaults
            if (logVal = 1 && pasteVal = 0)
                extraParams := ""           ; f(r) — both defaults, omit
            else if (logVal = 0 && pasteVal = 0)
                extraParams := ", 0"        ; f(r, 0) — ShortBP: log=0, paste stays default
            else if (logVal = 0 && pasteVal = 1)
                extraParams := ", 0, 1"     ; f(r, 0, 1) — LongBP: log=0, paste=1
            else
                extraParams := ", 1, 1"     ; f(r, 1, 1) — unusual but valid

            options := "B0X" StrReplace(StrReplace(options, "B0", ""), "X", "")

            if commentInput != "" || autoComment != "" {
                commentText := " `; " autoComment commentInput
                commentText := StrReplace(commentText, "words ,", "words,")
                commentText := StrReplace(commentText, "word ,",  "word,")
                commentText := StrReplace(commentText, "word .",  "word.")
                commentText := StrReplace(commentText, "words .", "words.")
                commentText := StrReplace(commentText, "(). (",   "(")
            }

            if InStr(replacementText, "`n") {
                ; Multiline paste — use continuation section inside the f() call
                ; Comment goes on the trigger line (after f(") for visual consistency with other formats
                openParenth := SubStr(replacementText, -1) = "`t" || SubStr(replacementText, -1) = " " ? "(RTrim0`n" : "(`n"
                wholeString := ":" options ":" triggerText "::f(`"" commentText "`n" openParenth replacementText "`n)`"" extraParams ")"
            } else {
                ; Single-line function call
                wholeString := ":" options ":" triggerText "::f(`"" replacementText "`"" extraParams ")" commentText
            }
        }
        else if InStr(replacementText, "`n") {
            ; Multi-line format, no function wrapper
            options := StrReplace(StrReplace(options, "B0", ""), "X", "")
            ; If last char of replacement text is tab or space, include 'RTrim0'.
            openParenth := SubStr(replacementText, -1) = "`t" || SubStr(replacementText, -1) = " " ? "(RTrim0`n" : "(`n"
            
            ; Build comment for multi-line format
            if commentInput != ""
                commentText := " `; " commentInput
            
            wholeString := ":" options ":" triggerText "::" commentText "`n" openParenth replacementText "`n)"
        }
        else {
            ; Plain vanilla, single-line, no function
            options := StrReplace(options, "X", "")
            
            if commentInput != ""
                commentText := " `; " commentInput
                
            wholeString := ":" options ":" triggerText "::" replacementText commentText
        }
        
        ; Handle different append modes
        if GetKeyState("Shift") {
            ; Shift held - copy to clipboard
            A_Clipboard := wholeString
            ToolTip("Copied to clipboard.")
            SetTimer () => ToolTip(), -2000
        }
        else {
            ; Determine target library based on radio button selection or auto-detection
            targetLibrary := Config.HotstringLibrary
            
            if Config.SeparateLibForBoilerplates {
                ; Check which radio button is selected
                if UI.Controls.Has("BPRadio") && UI.Controls["BPRadio"].Value {
                    ; BP radio button is selected
                    targetLibrary := Config.BoilerplateHotstringLibrary
                }
                else if UI.Controls.Has("ACRadio") && UI.Controls["ACRadio"].Value {
                    ; AC radio button is selected
                    targetLibrary := Config.HotstringLibrary
                }
                else {
                    ; No radio button selected, use auto-detection (fallback to AC)
                    targetLibrary := Config.HotstringLibrary
                }
            }
            
            ; Append to library file
            ; UTF-8 explicitly: AHK loads the libraries as UTF-8, but FileAppend's default
            ; is the ANSI code page, which would write a diacritic (ø) as a byte AHK can't read.
            if IsObject(noSortPlan) {
                if !this._InsertInNoSort(wholeString, noSortPlan)
                    return
            } else
                FileAppend("`n" wholeString, targetLibrary, "UTF-8")
            
            ; Both normal and Ctrl+Click register the hotstring live (no restart needed).
            ; Normal click: also runs AutoEnterNewReplacement and hides the form.
            ; Ctrl+Click: stays open for adding multiple entries in succession.
            ; Use SetTimer so RegisterHotstringLive runs on its own thread,
            ; independent of any blocking in AutoEnterNewReplacement (e.g. WinWaitActive).
            ;
            ; IMPORTANT: Capture isFuncStyle NOW (at append time), not inside
            ; RegisterHotstringLive. Because the timer fires asynchronously, by the
            ; time RegisterHotstringLive runs the user may have clicked "Make as f()
            ; Function" or the form state may have otherwise shifted. Passing these
            ; values explicitly guarantees the live-registered hotstring matches
            ; what was written to the library file.
            optsCopy  := options
            trigCopy  := triggerText
            replCopy  := replacementText
            isFuncStyle := (UI.Controls["FunctionCheck"].Value = 1)
            pasteCapture := UI.Controls["PasteCheck"].Value
            logCapture   := UI.Controls["LogCheck"].Value
            reloadNeeded := IsObject(noSortPlan)
            SetTimer(() => UIActions.RegisterHotstringLive(optsCopy, trigCopy, replCopy, isFuncStyle, logCapture, pasteCapture, reloadNeeded), -1)
            
            if GetKeyState("Ctrl") {
                ; Stay open for next entry
                ToolTip("Added: " wholeString)
                SetTimer(() => ToolTip(), -2500)
            }
            else {
                ; Auto-enter replacement if enabled, then close
                if Config.AutoEnterNewEntry = 1
                    this.AutoEnterNewReplacement()
                else
                    UI.MainForm.Hide()
            }
        }
    }

    ; Register a newly-appended hotstring live using AHK's Hotstring() function,
    ; without requiring a script restart. Called by normal (non-Ctrl) Append click.
    ; isFuncStyle is passed in from AppendHotstring (captured at append time) rather
    ; than re-read from UI state here, because this method runs on a deferred timer
    ; and the UI could have changed between the append and the registration.
    static RegisterHotstringLive(options, triggerText, replacementText, isFuncStyle, logVal := 1, pasteVal := 0, forceReload := false) {
        ; Items put in the no-sort section must load ABOVE a shorter item they tie with.
        ; A live Hotstring() is created after everything else, so it would lose that tie
        ; until the next restart.  Reload instead.
        if forceReload {
            Reload()
            return
        }

        ; Determine the effective options string as built by AppendHotstring.
        ; Function-style entries use B0X; multi-line and plain entries strip those.
        isMultiLine  := InStr(replacementText, "`n")

        if isFuncStyle && isMultiLine {
            ; Multiline f() hotstrings can't be registered live via Hotstring() —
            ; the replacement would need a continuation section at runtime. Reload instead.
            Reload()
        }
        else if isFuncStyle {
            effectiveOpts := "B0X" StrReplace(StrReplace(options, "B0", ""), "X", "")
            ; Same criterion as the libraries' #HotIf, so the live rule obeys the
            ; skiplist / on-off toggle exactly as it will after a reload.  Hotstring()
            ; otherwise registers with no criterion (auto-execute ends on "HotIf").
            ; The string form must match that #HotIf text exactly, or it throws.
            HotIf "AutoCorrectionsActivelyRunning()"
            ; Use a factory function so replacementText is captured by value, not by reference.
            Hotstring(":" effectiveOpts ":" triggerText, _MakeFuncHS(replacementText, logVal, pasteVal))
            HotIf
            UIActions.BeepAppended()
        }
        else if isMultiLine {
            ; Multi-line hotstrings can't be registered live via Hotstring() --
            ; the replacement would need to be a continuation section, which
            ; isn't supported at runtime. Fall back to a silent reload instead.
            Reload()
        }
        else {
            ; Plain single-line hotstring -- pass replacement string directly.
            effectiveOpts := StrReplace(options, "X", "")
            HotIf "AutoCorrectionsActivelyRunning()" ; see the f() branch above
            Hotstring(":" effectiveOpts ":" triggerText, replacementText)
            HotIf
            UIActions.BeepAppended()
        }
    }

    ; The old version reloaded after every append, and the startup beep said "the
    ; rule took".  Live registration skips the reload, so give that signal here.
    ; Reload paths (multi-line rules) don't call this: the startup beep covers them.
    static BeepAppended() {
        if Config.BeepOnAppend
            SoundBeep(1100, 150)
    }
    
    ; Auto-enter the replacement in the active document
    static AutoEnterNewReplacement() {
        ; Save current clipboard
        oldClipboard := ClipboardAll()
        
        try {
            ; Close any validity dialogs that might still be open
            if IsObject(UIActions.ValidityDialog) {
                try {
                    UIActions.ValidityDialog.Destroy()
                    Sleep(50)
                } catch {
                    ; Dialog already closed, ignore
                }
            }
            
            ; Hide main form
            UI.MainForm.Hide()
            
            ; Wait a bit longer for any dialogs to close
            Sleep(100)
            
            ; Try to activate target window
            try {
                WinActivate(State.TargetWindow)
            } catch Error as err {
                Debug("AutoEnterNewReplacement: Could not activate target window: " err.Message)
            }
            
            ; Wait for target window to be active, with longer timeout
            if !WinWaitActive(State.TargetWindow, , 5) {  ; Increased to 5 seconds
                Debug("AutoEnterNewReplacement: Target window failed to become active within timeout")
                A_Clipboard := oldClipboard
                return
            }
            
            ; Additional delay to ensure window is fully active and ready
            Sleep(150)
            
            ; NOW copy the current selection
            A_Clipboard := ""
            Send("^c")
            
            if !ClipWait(1.0) {
                Debug("AutoEnterNewReplacement: ClipWait timeout - no text copied")
                A_Clipboard := oldClipboard
                return
            }
            
            ; Remove whitespace for comparison
            State.OrigTriggerTypo := Trim(State.OrigTriggerTypo)
            currentSelection := Trim(A_Clipboard)
            
            Debug("AutoEnterNewReplacement: Comparing - orig: '" State.OrigTriggerTypo "' current: '" currentSelection "'")
            
            ; Check if the original text is still selected and unchanged
            if (State.OrigTriggerTypo = currentSelection && 
                State.OrigTriggerTypo = UI.Controls["TriggerEdit"].Text) {
                
                ; Determine if we need to preserve trailing space
                hasSpace := (A_Clipboard != "" && SubStr(A_Clipboard, -1) = " ") ? " " : ""
                
                ; Send the replacement text
                replacementText := UI.Controls["ReplacementEdit"].Text hasSpace
                Send(replacementText)
                
                Debug("AutoEnterNewReplacement: Successfully entered replacement: " replacementText)
            } else {
                Debug("AutoEnterNewReplacement: Selection mismatch - orig: '" State.OrigTriggerTypo "' current: '" currentSelection "'")
            }
            
        } catch Error as err {
            LogError("AutoEnterNewReplacement: Error - " err.Message)
        } finally {
            ; Always restore clipboard
            A_Clipboard := oldClipboard
        }
    }
}

; =============== HOTSTRING VALIDATION ===============

class Validation {
    ; Set by the last validation when the new item is only blocked by shorter AC items
    ; above it, and would work if it went into the no-sort section.  0 otherwise.
    ; { anchor, anchorText, key } -- see _PlanNoSort().
    static NoSortPlan := 0
    ; Set when the new item works now, but only while longer AC Main List items stay
    ; above it (see _PlanMoveLonger).  { items: [{index, text}], insertAt, insertAtText, key }
    static MoveLongerPlan := 0

    ; Parsed library items, re-read only when a library (or the #Include chain) changes.
    static _cache := 0
    static _cacheKey := ""

    ; Validate a hotstring for potential issues
    static ValidateHotstring(options, triggerText, replacementText) {
        this.NoSortPlan := 0
        this.MoveLongerPlan := 0
        result := {
            validOpts: "",
            validHot: "",
            validRep: "",
            showLookupBox: 0,
            lookupSource: "AC",   ; "AC", "BP" or "DI" — which file the last conflict came from
            combinedMsg: ""
        }
        
        ; Validate options
        if options = "" {
            result.validOpts := Config.ValidOkMessage
        }
        else {
            validOptionRegex := "(\*|B0|\?|SI|C|K[0-9]{1,3}|SE|X|SP|O|R|T)"
            remainingOptions := RegExReplace(options, validOptionRegex, "")
            
            if remainingOptions = "" {
                result.validOpts := Config.ValidOkMessage
            }
            else {
                optionTips := InStr(remainingOptions, ":") ? "Don't include the colons.`n" : ""
                optionTips .= " ;  a block text assignment to var
                (
                Common options. From AHK docs
                   * - ending char not needed
                   ? - trigger inside other words
                   C - case-sensitive
                --used with f() function--
                   B0 - no backspacing (leave trigger)
                   X - execute code
                --below are moot with f() function--
                   SI - send input mode
                   SE - send event mode
                   Kn - set key delay (n is a digit)
                   O - omit end char
                   R - send raw text
                )"
                
                result.validOpts := "Invalid Hotstring Options found.`n---> " remainingOptions "`n" optionTips
            }
        }
        
        ; Validate trigger string
        this._ValidateTriggerString(triggerText, options, replacementText, result)
        
        ; Validate replacement string
        if replacementText = "" {
            result.validRep := "Replacement string box should not be empty."
        }
        else if SubStr(replacementText, 1, 1) = ":" {
            result.validRep := "Don't include the colons."
        }
        else if replacementText = triggerText {
            result.validRep := "Replacement string SAME AS Trigger string."
        }
        else {
            result.validRep := Config.ValidOkMessage
        }
        
        ; Check for mismatch between f() function checkbox state and options/replacement
        ; Only applies to single-line AC items (not boilerplate, not multiline)
        if State.IsBoilerplate = 0 && !InStr(replacementText, "`n") {
            isFuncCall   := SubStr(LTrim(replacementText), 1, 2) = 'f("'
            hasB0X       := InStr(options, "B0") || InStr(options, "X")
            checkboxOn   := UI.Controls["FunctionCheck"].Value = 1
            mismatchMsg  := ""

            if checkboxOn && !isFuncCall && !hasB0X {
                ; Checkbox on but replacement is not yet an f() call — fine, will be wrapped on Append.
                ; No warning needed.
            } else if !checkboxOn && isFuncCall && !hasB0X {
                mismatchMsg := "Replacement looks like an f() call but B0X options are missing.`nEither add B0X to options, or check the 'Make as f() Function' box."
            } else if !checkboxOn && !isFuncCall && hasB0X {
                mismatchMsg := "Options contain B0 or X but the replacement is not an f() call.`nEither remove B0/X from options, or check the 'Make as f() Function' box."
            } else if !checkboxOn && isFuncCall && hasB0X {
                mismatchMsg := "Replacement is an f() call with B0X options but the 'Make as f() Function' checkbox is unchecked.`nConsider checking the box so future edits stay consistent."
            }

            if mismatchMsg != "" && result.validOpts = Config.ValidOkMessage
                result.validOpts := mismatchMsg
            else if mismatchMsg != ""
                result.validOpts .= "`n" mismatchMsg
        }

        ; Combine all validation messages
        result.combinedMsg := "OPTIONS BOX `n" result.validOpts "*|*HOTSTRING BOX `n" result.validHot "*|*REPLACEMENT BOX `n" result.validRep "*|*" result.showLookupBox "*|*" result.lookupSource
        
        return result
    }
    
    ; Validate trigger string against existing hotstrings.
    ; The conflict logic is the shared HsConflict engine (..\Includes\HotstringConflicts.ahk),
    ; the same one ConflictingStringLocator uses.  The proposed item is placed where Append
    ; would really put it (bottom of the AC or BP file) and compared both ways with every
    ; library item, so the report says WHICH item would stop working, and why.
    static _ValidateTriggerString(triggerText, options, replacementText, result) {
        validHotDupes := ""
        validHotMisspells := ""

        if triggerText = "" || triggerText = Config.BoilerplatePrefix || triggerText = Config.BoilerplateSuffix {
            result.validHot := "HotString box should not be empty."
            return
        }

        if InStr(triggerText, ":") {
            result.validHot := "Don't include colons."
            return
        }

        try {
            lib := this._LoadLibraryItems()
            multiLib := Config.MultiLibActive()
            newItem := this._MakeProposedItem(options, triggerText, replacementText, lib)

            found := this._FindConflicts(newItem, lib.items, true)   ; true: also "Fragile" pairs
            for r in found {
                existing := (r.b == newItem) ? r.a : r.b
                validHotDupes .= "`n" this._ConflictMessage(r, newItem, multiLib)
                result.showLookupBox := 1
                result.lookupSource := existing.lib
            }

            ; Blocked only by shorter AC items above it?  Then it can go in the no-sort section.
            this.NoSortPlan := this._PlanNoSort(newItem, found, lib, options, triggerText, replacementText)
            ; Works now, but only while longer items stay above it?  Offer to move those.
            this.MoveLongerPlan := this._PlanMoveLonger(newItem, found, lib, options, triggerText, replacementText)

            ; Check for previously removed hotstrings
            propOpts := StrReplace(StrReplace(options, "B0", ""), "X", "")
            if FileExist(Config.RemovedHsFile) {
                removedContent := FileRead(Config.RemovedHsFile)

                loop parse, removedContent, "`n", "`r" {
                    if RegExMatch(A_LoopField, "i):(?P<Opts>[^:]*):(?P<Trig>[^:]+)", &match) {
                        removedOpts := StrReplace(StrReplace(Trim(match.Opts), "B0", ""), "X", "")
                        if triggerText = LTrim(match.Trig) && propOpts = removedOpts {
                            validHotDupes .= "`nWarning: A duplicate trigger string was previously removed.`n----> " A_LoopField
                            continue
                        }
                    }
                }
            }
        }
        catch as err {
            validHotDupes := "`nError reading hotstring library. Please check file.`n(" err.Message ")"
            this.NoSortPlan := 0
            this.MoveLongerPlan := 0
        }

        ; Format the duplicate messages
        if validHotDupes != ""
            validHotDupes := SubStr(validHotDupes, 2)  ; Trim leading newline

        ; Check for potential misspellings
        if State.TriggerMatches > 0 {
            validHotMisspells := "This trigger string will misspell [" State.TriggerMatches "] words."
        }

        ; Combine results
        if validHotDupes && validHotMisspells
            result.validHot := validHotDupes "`n-" validHotMisspells
        else if !validHotDupes && !validHotMisspells
            result.validHot := Config.ValidOkMessage
        else
            result.validHot := validHotDupes validHotMisspells
    }

    ; Compares the proposed item with every library item that could be involved.
    ; Returns an array of HsConflict findings ({kind, a, b, why, partial, ...}).
    ; Same-trigger pairs where one is *-only and the other ?-only (e.g. :*:teh / :?:teh)
    ; are tolerated by the engine, and two triggers that don't contain each other
    ; (e.g. teh / hte) are never compared.
    ; fragile = true also returns "Fragile" pairs, but only the ones that matter here:
    ; the new (shorter) AC item ties with a longer AC item that isn't in the no-sort
    ; section.  Then sorting the new item into the Main List could block the longer one.
    ; (A longer item in BP, or in the no-sort section, always stays above it.)
    static _FindConflicts(newItem, items, fragile := false) {
        found := []
        for e in items {
            if !InStr(e.trig, newItem.trig) && !InStr(newItem.trig, e.trig)
                continue   ; neither trigger contains the other: can't conflict
            r := HsConflict.Compare(e, newItem, true, fragile)   ; true: B0 and X don't make options "different"
            if !IsObject(r)
                continue
            if (r.kind = "Fragile") && !((r.a == newItem) && (newItem.lib = "AC") && (r.b.lib = "AC") && !r.b.inNoSort)
                continue
            found.Push(r)
        }
        return found
    }

    ; One report entry for a finding, worded from the new item's point of view.
    ; The location tag ("[line 489]" or "[AC line 489]") is what _ParseConflictTargets()
    ; and the Look Up button read, so keep that shape.
    static _ConflictMessage(r, newItem, multiLib) {
        isNew := (r.b == newItem)   ; is the NEW item the one that gets hurt?
        e := isNew ? r.a : r.b
        tag := multiLib ? "[" e.lib " line " e.index "]" : "[line " e.index "]"
        switch r.kind {
            case "Dup":
                msg := "Duplicate trigger string found " tag "."
            case "Redundant":
                if isNew
                    msg := "Not needed: the item at " tag " already gives the same result, so your new item would never change anything."
                else
                    msg := "Your new item gives the same result as the longer item at " tag ", so that one would become redundant (it could be deleted)."
            case "Fragile":
                msg := "OK for now, but only while the longer item at " tag " stays above your new item.  If you sort your new item into the Main List, it could land above that one and block it.  Moving that item into the no-sort section makes the pair safe."
            case "Order":
                if isNew && (e.lib = newItem.lib)
                    msg := "Wrong order: the shorter item at " tag " is above where your new item would go, so it fires first and blocks it.  Your new item can still work if it goes above that one" (newItem.lib = "AC" ? ", in the no-sort section." : ".")
                else if isNew
                    msg := "Wrong order: the shorter item at " tag " blocks your new item, because " e.lib " loads before " newItem.lib ".  This needs a manual fix."
                else
                    msg := "Your new item would block the longer item at " tag ", because " newItem.lib " loads before " e.lib ".  This needs a manual fix."
            default:   ; "Dead"
                if isNew {
                    if r.why = "noZ"
                        msg := "Conflict found " tag ": that item fires partway through your new trigger, and since it has no Z reset, your new item then fires on the changed text."
                    else if r.why = "same"
                        msg := "Duplicate trigger string found (different options) " tag ".  That item fires first, so your new item can never fire."
                    else
                        msg := "Conflict found " tag ": that item fires first while your new trigger is being typed, so your new item can never fire."
                } else {
                    if r.why = "noZ"
                        msg := "Conflict found " tag ": your new item fires partway through that item's trigger, and since it has no Z reset, that item then fires on the changed text."
                    else if r.why = "same"
                        msg := "Duplicate trigger string found (different options) " tag ".  Your new item fires first, so that item could never fire."
                    else
                        msg := "Conflict found " tag ": your new item fires first while that item's trigger is being typed, so that item could never fire."
                }
        }
        if r.partial = "mid"
            msg .= "  (Only partly: " (isNew ? "your new item" : "that item") " still works in the middle of words.)"
        else if r.partial = "case"
            msg .= "  (Only partly: " (isNew ? "your new item" : "that item") " still works for other capitalizations.)"
        return msg "`n---> " e.line
    }

    ; The proposed hotstring as an HsConflict item, with the options Append will really
    ; write, placed where Append will really put it: the bottom of the AC or BP file.
    static _MakeProposedItem(options, triggerText, replacementText, lib) {
        isBp := Config.SeparateLibForBoilerplates && UI.Controls.Has("BPRadio") && UI.Controls["BPRadio"].Value = 1
        tag := isBp ? "BP" : "AC"
        ; Same option handling as AppendHotstring()
        if UI.Controls["FunctionCheck"].Value = 1
            effOpts := "B0X" StrReplace(StrReplace(options, "B0", ""), "X", "")
        else if InStr(replacementText, "`n")
            effOpts := StrReplace(StrReplace(options, "B0", ""), "X", "")
        else
            effOpts := StrReplace(options, "X", "")
        info := lib.libs[tag]
        n := info.lineCount + 1
        return HsConflict.NewItem(effOpts, triggerText, replacementText, replacementText != "", false
            , info.zEnd, tag, n, info.order * 1000000 + n, false
            , ":" effOpts ":" triggerText "::" replacementText)
    }

    ; If the new item is blocked only because shorter AC items sit above the bottom of
    ; the file (an "Order" finding, e.g. new :*?:ngiht:: vs existing :*?:iht::), work out
    ; where in the no-sort section it would go, re-check it there, and return a plan
    ; only when that position comes back completely clean.
    static _PlanNoSort(newItem, found, lib, options, triggerText, replacementText) {
        marks := lib.acMarks
        if (newItem.lib != "AC") || !IsObject(marks) || !marks.insertAt || !found.Length
            return 0
        anchor := marks.insertAt   ; bottom of the no-sort section
        for r in found {
            if (r.kind != "Order") || !(r.b == newItem) || (r.a.lib != "AC")
                continue
            ; A blocker that is itself in the no-sort section: go directly above it
            if r.a.inNoSort && (r.a.index < anchor)
                anchor := r.a.index
        }
        if (anchor = marks.insertAt) {
            ; Make sure there was at least one movable Order finding
            any := false
            for r in found
                any := any || ((r.kind = "Order") && (r.b == newItem) && (r.a.lib = "AC"))
            if !any
                return 0
        }
        if (anchor > lib.acLines.Length)
            return 0
        z := lib.acZAt[anchor]   ; #Hotstring Z state at that line
        moved := HsConflict.NewItem(newItem.opts, newItem.trig, newItem.repl, newItem.hasRepl, false
            , z, "AC", anchor, 2000000 + anchor - 0.5, true, newItem.line)
        if this._FindConflicts(moved, lib.items).Length
            return 0   ; would still clash with something there
        return {anchor: anchor, anchorText: RTrim(lib.acLines[anchor], "`r")
            , key: this.PlanKey(options, triggerText, replacementText)}
    }

    ; If the only findings are "Fragile" ones (the new item works now, but only while
    ; longer AC Main List items stay above it), plan to move those longer items to the
    ; bottom of the no-sort section.  Each is re-checked there first: the plan is only
    ; offered if the move creates no conflict the item didn't already have, and only
    ; for complete one-line items (not blockers, not multi-line items).
    static _PlanMoveLonger(newItem, found, lib, options, triggerText, replacementText) {
        marks := lib.acMarks
        if !found.Length || !IsObject(marks) || !marks.insertAt || (marks.insertAt > lib.acLines.Length)
            return 0
        longers := [], seen := Map()
        for r in found {
            if (r.kind != "Fragile")
                return 0   ; real conflicts too: those come first
            b := r.b
            if seen.Has(b.index)
                continue
            if b.blocker || !this._IsOneLineItem(lib.acLines, b.index)
                return 0
            seen[b.index] := true
            longers.Push(b)
        }
        if !longers.Length
            return 0
        at := marks.insertAt
        for k, b in longers {
            before := this._ConflictKeys(b, b, lib.items, newItem)
            moved := HsConflict.NewItem(b.opts, b.trig, b.repl, b.hasRepl, b.blocker
                , lib.acZAt[at], "AC", at, 2000000 + at - 1 + k / 100, true, b.line)
            for key in this._ConflictKeys(moved, b, lib.items, newItem)
                if !before.Has(key)
                    return 0
        }
        items := []
        for b in longers
            items.Push({index: b.index, text: b.line})
        return {items: items, insertAt: at, insertAtText: RTrim(lib.acLines[at], "`r")
            , key: this.PlanKey(options, triggerText, replacementText)}
    }

    ; The conflicts an item has with the library (skipping self, its original copy) and
    ; with the new item, as a Map of "kind:lib:line" keys.
    static _ConflictKeys(item, self, items, newItem) {
        keys := Map()
        for e in items {
            if (e == self)
                continue
            if !InStr(e.trig, item.trig) && !InStr(item.trig, e.trig)
                continue
            r := HsConflict.Compare(e, item)
            if IsObject(r)
                keys[r.kind ":" e.lib ":" e.index] := true
        }
        r := HsConflict.Compare(item, newItem, true)
        if IsObject(r)
            keys[r.kind ":new"] := true
        return keys
    }

    ; True if line idx is a complete one-line hotstring: something after the "::", and
    ; no continuation section or { } block on the next line.  Only these can be moved.
    static _IsOneLineItem(lines, idx) {
        if (idx > lines.Length)
            return false
        line := RTrim(lines[idx], "`r")
        if !RegExMatch(line, "::(.*)$", &m) || (Trim(RegExReplace(m[1], "\s+;.*$"), " `t") = "")
            return false
        k := idx + 1
        while (k <= lines.Length) && (Trim(lines[k], " `t`r") = "")
            k++
        c := (k <= lines.Length) ? SubStr(Trim(lines[k], " `t`r"), 1, 1) : ""
        return !((c = "(") || (c = "{"))
    }

    ; Identifies the form state a no-sort plan was made for.
    static PlanKey(options, triggerText, replacementText) {
        isBp := UI.Controls.Has("BPRadio") && UI.Controls["BPRadio"].Value
        return options "|" triggerText "|" replacementText "|" UI.Controls["FunctionCheck"].Value "|" isBp
    }

    ; Reads and parses the libraries in #Include order (BP, AC, DI).  Cached; re-read
    ; only when a library, AutoCorrect2.ahk or AutoCorrectSystem.ahk changes, or when
    ; the BP/DI settings change.  Returns:
    ;   items    - HsConflict items for every scanned hotstring line
    ;   libs     - Map tag -> {order, lineCount, zEnd, path}
    ;   acMarks  - FindMarkers() result for the AC file
    ;   acLines  - the AC file's lines (for the no-sort insert point)
    ;   acZAt    - #Hotstring Z state before each AC line
    ; Scanned ranges (unchanged from earlier versions, except AC):
    ;   AC from the ACitemsStartAt marker to the END of the file -- so the Nullifiers
    ;      are included, and so are newly appended items not yet sorted into the Main List
    ;   BP below "; MARK: Personal Hotstrings" (whole file if there's no MARK), only when
    ;      SeparateLibForBoilerplates=1
    ;   DI the whole file, only when it is loaded
    static _LoadLibraryItems() {
        bpOn := (Config.SeparateLibForBoilerplates = 1)
        diOn := Config.DiacriticsActive() ? 1 : 0
        systemFile := "..\Includes\AutoCorrectSystem.ahk"
        defs := [
            {tag: "BP", order: 1, path: Config.BoilerplateHotstringLibrary, scan: bpOn},
            {tag: "AC", order: 2, path: Config.HotstringLibrary, scan: true},
            {tag: "DI", order: 3, path: Config.DiacriticHotstringLibrary, scan: diOn}
        ]
        key := bpOn "|" diOn
        for f in [A_ScriptFullPath, systemFile, defs[1].path, defs[2].path, defs[3].path]
            key .= "|" f "=" (FileExist(f) ? FileGetTime(f, "M") "/" FileGetSize(f) : "-")
        if IsObject(this._cache) && (key = this._cacheKey)
            return this._cache

        for d in defs {
            SplitPath(d.path, &fileName)
            d.name := fileName
        }
        zStarts := HsConflict.ZStartStates(A_ScriptFullPath, defs, Map("AutoCorrectSystem.ahk", systemFile))
        out := {items: [], libs: Map(), acMarks: 0, acLines: [], acZAt: []}
        zOn := false
        for d in defs {
            if zStarts.Has(d.tag)
                zOn := zStarts[d.tag]
            info := {order: d.order, lineCount: 0, zEnd: zOn, path: d.path}
            out.libs[d.tag] := info
            if !FileExist(d.path)
                continue
            lines := StrSplit(FileRead(d.path, "UTF-8"), "`n")
            info.lineCount := lines.Length
            marks := (d.tag = "AC") ? HsConflict.FindMarkers(lines) : {startAt: 1, endAt: lines.Length, noSortEnd: 0, insertAt: 0}
            startAt := marks.startAt
            if (d.tag = "AC") {
                out.acMarks := marks
                out.acLines := lines
            } else if (d.tag = "BP") {
                for n, raw in lines {
                    if InStr(raw, "; MARK: Personal Hotstrings") {
                        startAt := n + 1
                        break
                    }
                }
            }
            for n, raw in lines {
                if (d.tag = "AC")
                    out.acZAt.Push(zOn)   ; state BEFORE line n
                line := RTrim(raw, "`r")
                t := LTrim(line, " `t")
                if (SubStr(t, 1, 1) = "#") {
                    zOn := HsConflict.ApplyHotstringDirective(t, zOn)
                    continue
                }
                if !d.scan || (n < startAt) || (SubStr(t, 1, 1) != ":")
                    continue
                item := HsConflict.ParseItem(line, n, d.tag, d.order, zOn, marks)
                if IsObject(item)
                    out.items.Push(item)
            }
            info.zEnd := zOn
        }
        this._cache := out
        this._cacheKey := key
        return out
    }
}

; =============== DICTIONARY FUNCTIONALITY ===============
; ===== Left-Clicking the "Look" Button Uses WordNet =====
; George A. Miller (1995). WordNet: A Lexical Database for English.
; Communications of the ACM Vol. 38, No. 11: 39-41.
; Christiane Fellbaum (1998, ed.) WordNet: An Electronic Lexical Database. Cambridge, MA: MIT Press.
; Princeton University "About WordNet." WordNet. Princeton University. 2010. 
; https://wordnet.princeton.edu/

; ======== Right-Clicking the Button uses GCIDE =========
; GNU Collaborative International Dictionary of English
; https://gcide.gnu.org.ua/
; =======================================================
class Dictionary {
    static instance := ""
    static definitions := Map()
    static isLoaded := false
    static isLoading := false
    static loadingStatus := ""
    static WORDNET_PATH := "..\Resources\Dictionary\WordNet-3.0\dict\"
    
    ; Callbacks run after the Definition GUI's buttons are built, before it is shown.
    ; Each is called as callback(dictGui, word, defEdit) and may add its own button.
    ; #Include modules PUSH onto this list (ChatGptWordLookup adds [Try ChatGPT],
    ; NonWordList adds [Non-word]).  It used to be one slot, so a second module
    ; assigning to it would silently knock the first module's button off.
    ; (Earlier _DefinitionGui / _DefinitionWord / _DefinitionEdit static properties
    ;  have been removed — they were relics of a polling-timer approach that was
    ;  replaced by this callback. They were only ever written to, never read.)
    static _PostShowCallbacks := []
    ; Old single-slot hook, still honored so an older ChatGptWordLookup.ahk that
    ; assigns to it keeps working.
    static _PostShowCallback := ""
    
    ; Start loading dictionary in background
    static StartBackgroundLoad() {
        if !this.isLoaded && !this.isLoading {
            this.isLoading := true
            this.loadingStatus := "Initializing..."
            SetTimer(() => this.LoadDictionary(), -100)
        }
    }
    
    ; Load dictionary data
    static LoadDictionary() {
        posMap := Map(
            "noun", "Loading nouns...",
            "verb", "Loading verbs...",
            "adj", "Loading adjectives...",
            "adv", "Loading adverbs..."
        )
        
        for dfile, statusMsg in posMap {
            this.loadingStatus := statusMsg
            
            indexFile := this.WORDNET_PATH "index." dfile
            dataFile := this.WORDNET_PATH "data." dfile
            
            if FileExist(indexFile) && FileExist(dataFile) {
                entries := this._ReadIndexFile(indexFile, dataFile)
                
                for word, def in entries {
                    if this.definitions.Has(word)
                        this.definitions[word] .= "`n[" dfile "]" def
                    else
                        this.definitions[word] := "[" dfile "]" def
                }
            }
        }
        
        this.isLoaded := true
        this.isLoading := false
        this.loadingStatus := "Ready"
    }
    
    ; Read data file for dictionary
    static _ReadDataFile(filePath) {
        if !FileExist(filePath)
            return Map()
            
        dataMap := Map()
        try {
            fileContent := FileRead(filePath, "UTF-8")
            isHeader := true
            
            for line in StrSplit(fileContent, "`n", "`r") {
                if line = ""
                    continue
                    
                if isHeader && RegExMatch(line, "^\d")
                    isHeader := false
                    
                if isHeader
                    continue
                    
                if InStr(line, "|") {
                    synsetOffset := SubStr(line, 1, 8)
                    if RegExMatch(line, "\|(.*)", &match) {
                        defText := Trim(match[1])
                        if defText != ""
                            dataMap[synsetOffset] := defText
                    }
                }
            }
        }
        return dataMap
    }

    ; Read index file for dictionary
    static _ReadIndexFile(filePath, dataFilePath) {
        if !FileExist(filePath)
            return Map()
            
        entries := Map()
        dataContent := this._ReadDataFile(dataFilePath)
        
        try {
            fileContent := FileRead(filePath, "UTF-8")
            isHeader := true
            
            for line in StrSplit(fileContent, "`n", "`r") {
                if line = ""
                    continue
                    
                if isHeader && SubStr(line, 1, 1) != " "
                    isHeader := false
                    
                if isHeader
                    continue
                    
                fields := StrSplit(RegExReplace(line, "\s+", " "), " ")
                if fields.Length < 4
                    continue
                    
                word := fields[1]
                offsets := []
                
                for field in fields {
                    if RegExMatch(field, "^\d{8}$") {
                        offsets.Push(field)
                        if offsets.Length >= 3
                            break
                    }
                }
                
                definitions := ""
                for offset in offsets {
                    if dataContent.Has(offset)
                        definitions .= "`n  • " dataContent[offset]
                }
                
                if definitions != ""
                    entries[word] := definitions
            }
        }
        return entries
    }
    
    ; Look up a word in the dictionary
    static LookupWord(word) {
        if !this.isLoaded {
            if !this.isLoading
                this.StartBackgroundLoad()
            return "Dictionary is still loading. Current status: " this.loadingStatus
        }
        
        ; Clean and prepare the search word
        word := StrLower(Trim(word))
        
        ; Try exact match first
        if this.definitions.Has(word)
            return this.definitions[word]
        
        ; Try with underscores instead of spaces
        wordWithUnderscores := StrReplace(word, A_Space, "_")
        if this.definitions.Has(wordWithUnderscores)
            return this.definitions[wordWithUnderscores]
        
        ; Try with spaces instead of underscores
        wordWithSpaces := StrReplace(word, "_", A_Space)
        if this.definitions.Has(wordWithSpaces)
            return this.definitions[wordWithSpaces]
        
        return "Word not found."
    }
    
    ; Find similar words for suggestions
    static FindSimilarWords(partial, limit := 5) {
        if !this.isLoaded {
            if !this.isLoading
                this.StartBackgroundLoad()
            return []
        }
        
        similar := []
        count := 0
        
        for word in this.definitions {
            if InStr(word, partial) = 1 && count < limit {
                similar.Push(word)
                count++
            }
        }
        
        return similar
    }
    
    ; Show dictionary definition in a GUI
    static ShowDefinitionGui(word) {
        ; Get the definition - use loading message if dictionary isn't ready yet
        if !this.isLoaded {
            if !this.isLoading {
                this.StartBackgroundLoad()
            }
            definition := "Dictionary is still loading...`n`nCurrent status: " this.loadingStatus "`n`nYou can still use 'Try GCIDE' or 'Ask AI' (if the ChatGptWordLookup.ahk module is present) while waiting, or close this window and try again in a moment."
        } else {
            definition := this.LookupWord(word)
        }
    
        dictGui := Gui()
        DpiKeepSize.Watch(dictGui)   ; keep its size across monitors with different scales
        dictGui.SetFont(Config.LargeFontSize, "Segoe UI")
        dictGui.SetFont(Config.FontColor)
        dictGui.BackColor := Config.FormColor
        
        dictGui.Add("Text", "y10", "Definition for: " word)
        
        ; Use Edit control styled as text for the definition
        defEdit := dictGui.Add("Edit", "xm y+10 w580 r10 ReadOnly -E0x200 -WantReturn -TabStop", definition)
        defEdit.Opt("Background" Config.FormColor)
        
        ; Add buttons
        closeBtn := dictGui.AddButton("x10 y+10", "Close")
        dictGui.AddButton("x+8", "Copy Text").OnEvent("Click", (*) => A_Clipboard := definition)
        dictGui.AddButton("x+8", "Try GCIDE").OnEvent("Click", (*) => Run("https://gcide.gnu.org.ua/?q=" word "&define=Define&strategy=."))
        
        ; Setup events
        closeBtn.OnEvent("Click", (*) => dictGui.Destroy())
        dictGui.OnEvent("Escape", (*) => dictGui.Destroy())
        
        ; Let #Include modules add their buttons (ChatGPT, Non-word, ...).
        if (this._PostShowCallback != "")
            this._PostShowCallback.Call(dictGui, word, defEdit)
        for callback in this._PostShowCallbacks
            callback.Call(dictGui, word, defEdit)
        
        dictGui.Show("AutoSize")
        closeBtn.Focus()
    }
}

; =============== UTILITY FUNCTIONS ===============

; Remembers where the user last left the HotstringHelper window.  Runtime state,
; not a setting, so it lives in its own tiny ini (like LastUpdateCheck.ini) and
; stays out of acSettings.ini / the SettingsManager.
class WindowPos {
    static File := "..\Data\hhWindowPos.ini"

    ; Called on WM_EXITSIZEMOVE -- once per drag, when the user lets go.
    static Save(wParam, lParam, msg, hwnd) {
        if (hwnd != UI.MainForm.Hwnd || !Config.RememberWindowPosition)
            return
        try {
            WinGetPos(&x, &y, , , UI.MainForm)
            IniWrite(x, this.File, "Window", "X")
            IniWrite(y, this.File, "Window", "Y")
        }
    }

    ; Show options for OPENING the form: the saved spot if it exists and is still
    ; on a monitor, otherwise centered (the original behaviour).
    static ShowOptions() {
        if !Config.RememberWindowPosition
            return "AutoSize yCenter"
        try {
            x := Integer(IniRead(this.File, "Window", "X"))
            y := Integer(IniRead(this.File, "Window", "Y"))
            Loop MonitorGetCount() {
                MonitorGetWorkArea(A_Index, &L, &T, &R, &B)
                if (x >= L - 50 && x < R - 50 && y >= T - 20 && y < B - 50)
                    return "AutoSize x" x " y" y
            }
        }
        return "AutoSize yCenter"
    }

    ; Show options for RE-showing the form (pane toggles, resize): stay where it
    ; is when the option is on; re-centre every time when it is off (original).
    static Keep() {
        return Config.RememberWindowPosition ? "AutoSize" : "AutoSize yCenter"
    }

    ; Forgets the saved spot, and re-centres HH only if it is open (a bare Show()
    ; opened it, with whatever it last held).
    static Reset(*) {
        try FileDelete(this.File)
        try if DllCall("IsWindowVisible", "Ptr", UI.MainForm.Hwnd)
            UI.MainForm.Show("AutoSize yCenter")
    }
}

; HH Replacement box spell check through the Windows spell checker (ISpellChecker,
; Win8+, offline; same dictionary as Windows' red squiggles).  Right-clicking a
; misspelled word shows Windows' suggestions instead of the Edit's own menu.
; How misspellings are shown depends on the SpellCheckSquiggles ini key:
;   1  A red squiggle under each misspelled word.  A plain Edit can't do that itself,
;      so its painting is hooked (SetWindowSubclass): after the Edit draws its text,
;      DrawSquiggles() draws a wavy line under each misspelled word.
;   0  The whole box's text turns red while it holds a misspelling (the original way).
class SpellMark {
    static checker := 0
    static avail := ""  ; "" until first use, then true/false.  Not "ready": names are case-insensitive, so Ready() would make it read-only
    static isRed := false
    static hooked := false
    static subclassCb := 0
    static errText := ""   ; the text that errs was worked out for
    static errs := []      ; its misspellings, from Errors()

    static __New() => OnMessage(0x205, ObjBindMethod(this, "OnRButtonUp")) ; WM_RBUTTONUP

    static Ready() {
        if (this.avail != "")
            return this.avail
        this.avail := false
        if !Config.SpellCheckReplacement
            return false
        try {
            factory := ComObject("{7AB36653-1796-484B-BDFA-E74F1DB7C1DC}", "{8E018A9D-2415-4677-BF08-794EA61F94BB}")
            buf := Buffer(85 * 2, 0)
            lang := DllCall("GetUserDefaultLocaleName", "Ptr", buf, "Int", 85) ? StrGet(buf) : "en-US"
            ComCall(4, factory, "WStr", lang, "Int*", &ok := 0)    ; IsSupported
            if !ok
                lang := "en-US"
            ComCall(5, factory, "WStr", lang, "Ptr*", &p := 0)     ; CreateSpellChecker
            this.checker := ComValue(13, p)
            this.avail := true
        }
        return this.avail
    }

    ; Misspellings in text as [{start (0-based, counts `r`n as 2), len}].
    static Errors(text) {
        errs := []
        if (text = "" || !this.Ready())
            return errs
        ComCall(4, this.checker, "WStr", text, "Ptr*", &pEnum := 0) ; Check -> IEnumSpellingError
        enum := ComValue(13, pEnum)
        while (ComCall(3, enum, "Ptr*", &pErr := 0) = 0) {          ; Next; S_FALSE = done
            err := ComValue(13, pErr)
            ComCall(3, err, "UInt*", &start := 0)                    ; get_StartIndex
            ComCall(4, err, "UInt*", &len := 0)                      ; get_Length
            errs.Push({start: start, len: len})
        }
        return errs
    }

    static Suggest(word) {
        list := []
        ComCall(5, this.checker, "WStr", word, "Ptr*", &pEnum := 0) ; Suggest -> IEnumString
        if !pEnum
            return list
        enum := ComValue(13, pEnum)
        while (list.Length < 12 && ComCall(3, enum, "UInt", 1, "Ptr*", &pStr := 0, "Ptr", 0) = 0) {
            list.Push(StrGet(pStr))
            DllCall("ole32\CoTaskMemFree", "Ptr", pStr)
        }
        return list
    }

    ; Runs on each keystroke and when HH opens; other code that sets the box's text
    ; catches up on the next keystroke (squiggles: on the next repaint).
    static Refresh() {
        if !this.Ready()
            return
        ctrl := UI.Controls["ReplacementEdit"]
        if Config.SpellCheckSquiggles {
            this.Hook(ctrl)
            DllCall("InvalidateRect", "Ptr", ctrl.Hwnd, "Ptr", 0, "Int", 0) ; repaint -> DrawSquiggles
            return
        }
        ; Whole box red while it holds a misspelling
        bad := this.Errors(ctrl.Text).Length > 0
        if (bad != this.isRed) {
            ctrl.SetFont(bad ? Config.ValidityDialogRed : Config.FontColor)
            this.isRed := bad
        }
    }

    ; ---------- Squiggles ----------

    ; Hooks the Replacement box's window procedure, once.
    static Hook(ctrl) {
        if this.hooked
            return
        this.subclassCb := CallbackCreate(ObjBindMethod(this, "SubclassProc"), , 6)
        if DllCall("comctl32\SetWindowSubclass", "Ptr", ctrl.Hwnd, "Ptr", this.subclassCb, "UPtr", 1, "UPtr", 0)
            this.hooked := true
        else
            CallbackFree(this.subclassCb), this.subclassCb := 0
    }

    ; The Edit does its own drawing first.  After WM_PAINT the squiggles go on top.
    ; An Edit also redraws a line directly (not through WM_PAINT) when you type or
    ; select, which can wipe a squiggle, so a key release, click, or scroll asks for
    ; one full repaint.  Only when there is something to draw, to keep it cheap.
    static SubclassProc(hwnd, msg, wParam, lParam, id, refData) {
        r := DllCall("comctl32\DefSubclassProc", "Ptr", hwnd, "UInt", msg, "Ptr", wParam, "Ptr", lParam, "Ptr")
        switch msg {
            case 0x000F:                                    ; WM_PAINT
                try this.DrawSquiggles(hwnd)
            case 0x0101, 0x0202, 0x0115, 0x020A:            ; WM_KEYUP, WM_LBUTTONUP, WM_VSCROLL, WM_MOUSEWHEEL
                if this.errs.Length
                    DllCall("InvalidateRect", "Ptr", hwnd, "Ptr", 0, "Int", 0)
            case 0x0082:                                    ; WM_NCDESTROY: unhook
                DllCall("comctl32\RemoveWindowSubclass", "Ptr", hwnd, "Ptr", this.subclassCb, "UPtr", 1)
                this.hooked := false
        }
        return r
    }

    ; Draws a red wavy line under each misspelled word, inside the Edit's text area.
    static DrawSquiggles(hwnd) {
        ; Re-check only when the text changed (covers code that sets .Text directly)
        len := DllCall("GetWindowTextLengthW", "Ptr", hwnd, "Int")
        buf := Buffer((len + 1) * 2, 0)
        DllCall("GetWindowTextW", "Ptr", hwnd, "Ptr", buf, "Int", len + 1)
        text := StrGet(buf)
        if (text !== this.errText) {
            this.errs := this.Errors(text)
            this.errText := text
        }
        if !this.errs.Length
            return

        hdc := DllCall("GetDC", "Ptr", hwnd, "Ptr")
        rc := Buffer(16, 0)
        DllCall("SendMessageW", "Ptr", hwnd, "UInt", 0xB2, "Ptr", 0, "Ptr", rc) ; EM_GETRECT: the text area
        DllCall("IntersectClipRect", "Ptr", hdc, "Int", NumGet(rc, 0, "Int"), "Int", NumGet(rc, 4, "Int")
            , "Int", NumGet(rc, 8, "Int"), "Int", NumGet(rc, 12, "Int"))
        hFont := DllCall("SendMessageW", "Ptr", hwnd, "UInt", 0x31, "Ptr", 0, "Ptr", 0, "Ptr") ; WM_GETFONT
        oldFont := DllCall("SelectObject", "Ptr", hdc, "Ptr", hFont, "Ptr")
        tm := Buffer(60, 0)
        DllCall("GetTextMetricsW", "Ptr", hdc, "Ptr", tm)
        lineH := NumGet(tm, 0, "Int")                     ; tmHeight
        ; Same red as the Validity dialog (picked for contrast with the form color).
        rgb := Integer("0x" RegExReplace(SubStr(Config.ValidityDialogRed, 2), "i)^0x"))
        bgr := ((rgb & 0xFF) << 16) | (rgb & 0xFF00) | ((rgb >> 16) & 0xFF)
        ; Squiggle size, scaled with DPI.  At 100-150%: a 2 px line, 3 px tall waves.
        s := A_ScreenDPI / 96
        penW := Max(2, Round(1.6 * s))
        pen := DllCall("CreatePen", "Int", 0, "Int", penW, "UInt", bgr, "Ptr")
        oldPen := DllCall("SelectObject", "Ptr", hdc, "Ptr", pen, "Ptr")
        amp := Max(3, Round(2.5 * s)), stepX := Max(3, Round(3 * s))
        size := Buffer(8, 0)
        for e in this.errs {
            pos := DllCall("SendMessageW", "Ptr", hwnd, "UInt", 0xD6, "Ptr", e.start, "Ptr", 0, "Ptr") ; EM_POSFROMCHAR
            if (pos = -1 || (pos & 0xFFFFFFFF) = 0xFFFFFFFF)
                continue
            x := pos & 0xFFFF, y := (pos >> 16) & 0xFFFF
            x := (x > 0x7FFF) ? x - 0x10000 : x           ; signed: scrolled out of view
            y := (y > 0x7FFF) ? y - 0x10000 : y
            word := SubStr(text, e.start + 1, e.len)
            DllCall("GetTextExtentPoint32W", "Ptr", hdc, "WStr", word, "Int", StrLen(word), "Ptr", size)
            w := NumGet(size, 0, "Int")
            if (w <= 0)
                continue
            yb := y + lineH - Ceil(penW / 2)              ; bottom of the text line, kept inside it
            n := Floor(w / stepX) + 1
            pts := Buffer(n * 8, 0)
            Loop n {
                NumPut("Int", x + (A_Index - 1) * stepX, pts, (A_Index - 1) * 8)
                NumPut("Int", (A_Index & 1) ? yb : yb - amp, pts, (A_Index - 1) * 8 + 4)
            }
            DllCall("Polyline", "Ptr", hdc, "Ptr", pts, "Int", n)
        }
        DllCall("SelectObject", "Ptr", hdc, "Ptr", oldPen)
        DllCall("DeleteObject", "Ptr", pen)
        DllCall("SelectObject", "Ptr", hdc, "Ptr", oldFont)
        DllCall("ReleaseDC", "Ptr", hwnd, "Ptr", hdc)
    }

    ; WM_RBUTTONUP is posted, so OnMessage sees it before the Edit turns it into its
    ; own context menu; returning 0 swallows it.  Off a misspelled word, the normal
    ; Edit menu shows as before.
    static OnRButtonUp(wParam, lParam, msg, hwnd) {
        if !UI.Controls.Has("ReplacementEdit") || hwnd != UI.Controls["ReplacementEdit"].Hwnd || !this.Ready()
            return
        ctrl := UI.Controls["ReplacementEdit"]
        text := ctrl.Text
        idx := SendMessage(0xD7, 0, lParam & 0xFFFFFFFF, ctrl) & 0xFFFF ; EM_CHARFROMPOS
        for e in this.Errors(text) {
            if (idx < e.start || idx > e.start + e.len)
                continue
            word := SubStr(text, e.start + 1, e.len)
            m := Menu()
            sugg := this.Suggest(word)
            for s in sugg
                m.Add(StrReplace(s, "&", "&&"), this.Replace.Bind(this, e.start, e.len, s))
            if !sugg.Length {
                m.Add("(no suggestions)", (*) => 0)
                m.Disable("(no suggestions)")
            }
            m.Add()
            m.Add("Add to dictionary", this.AddWord.Bind(this, word))
            m.Add()
            ; The Edit's own items, since this menu replaces it (a plain Edit has no Redo).
            m.Add("Undo", (*) => SendMessage(0xC7, 0, 0, ctrl))       ; EM_UNDO
            m.Add()
            m.Add("Cut", (*) => SendMessage(0x300, 0, 0, ctrl))       ; WM_CUT
            m.Add("Copy", (*) => SendMessage(0x301, 0, 0, ctrl))      ; WM_COPY
            m.Add("Paste", (*) => SendMessage(0x302, 0, 0, ctrl))     ; WM_PASTE
            m.Add()
            m.Add("Select All", (*) => SendMessage(0xB1, 0, -1, ctrl)) ; EM_SETSEL
            SetTimer(() => m.Show(), -1)
            return 0
        }
    }

    static Replace(start, len, s, *) {
        ctrl := UI.Controls["ReplacementEdit"]
        text := ctrl.Text
        ctrl.Text := SubStr(text, 1, start) s SubStr(text, start + len + 1)
        ; Setting .Text raises no Change event, so run the box's Change handlers here.
        UIActions.FilterWordLists()
        UIActions.UpdateToggleButtonText()
        this.Refresh()
        caret := start + StrLen(s) ; caret after the new word, so one Backspace trims it
        ctrl.Focus()
        SendMessage(0xB1, caret, caret, ctrl) ; EM_SETSEL
    }

    static AddWord(word, *) {
        ComCall(6, this.checker, "WStr", word) ; Add: Windows' user dictionary, shared system-wide
        this.errText := ""                     ; so the squiggles get re-checked
        this.Refresh()
    }
}

class Utils {
    ; ============================================================
    ; ===== EDITOR NAVIGATION =====
    ; Shared "open this file at this line" plumbing, modeled on ScriptAuditor.ahk.
    ; Everything funnels through OpenFileAtLine() so there is exactly one place
    ; that knows how to talk to the editor.
    ; ============================================================

    ; Expand a possibly-relative path (e.g. "..\Data\Foo.txt") into a full path.
    ; Editors launched via command line don't inherit our working directory, so
    ; relative paths must be resolved before they're handed off.
    static ResolveFullPath(path) {
        if (path = "")
            return ""
        buf := Buffer(32768, 0)
        len := DllCall("GetFullPathNameW", "Str", path, "UInt", 16384, "Ptr", buf, "Ptr", 0, "UInt")
        return len ? StrGet(buf, "UTF-16") : path
    }

    ; Open a file in the configured editor, jumping to lineNum if given.
    ; Preferred path: Config.EditorCmd, a command template with {file}/{line}.
    ; Fallback path: launch Config.EditorPath, then send Ctrl+G (legacy behavior).
    static OpenFileAtLine(filePath, lineNum := 1) {
        if (filePath = "")
            return false
        if (lineNum < 1)
            lineNum := 1

        if (Config.EditorCmd != "") {
            fullPath := this.ResolveFullPath(filePath)
            cmd := StrReplace(Config.EditorCmd, "{file}", fullPath)
            cmd := StrReplace(cmd, "{line}", lineNum)
            Debug("OpenFileAtLine running: " cmd)
            try {
                Run(cmd)
                return true
            }
            catch as err {
                ; Bad template or missing exe -- log it and drop through to legacy.
                LogError("EditorCmd failed (" err.Message "): " cmd)
            }
        }

        return this._OpenFileAtLineLegacy(filePath, lineNum)
    }

    ; Legacy fallback: open the file, activate the window, then Ctrl+G the line
    ; number. Note that Enter is deliberately NOT sent -- this matches the old
    ; behavior, where the user confirms the jump in the editor's goto box.
    static _OpenFileAtLineLegacy(filePath, lineNum := 1) {
        ; Editor title bars show the bare file name, so match on that.  (The diacritic
        ; library is "..\Includes\DiacriticHotstrings.ahk", which no title contains.)
        SplitPath(filePath, &winName)
        try {
            if !WinExist(winName) {
                Run(Config.EditorPath ' "' filePath '"')
                counter := 0
                while !WinExist(winName) {
                    Sleep(50)
                    if (++counter > 100) {
                        LogError("Timed out waiting for editor window: " filePath)
                        return false
                    }
                }
            }
            WinActivate(winName)
            Sleep(300)
            if (lineNum > 1)
                SendInput("^g" lineNum)
            return true
        }
        catch as err {
            ; Caller decides whether to surface this to the user.
            LogError("Cannot open " filePath " in editor: " err.Message)
            return false
        }
    }

    ; Find the line number of the first line of filePath that contains needle.
    ; A hotstring definition line (starts with a colon) wins over any other match,
    ; so searching for replacement text lands on the definition, not a comment.
    ; Returns 0 when not found or unreadable.
    static FindLineInFile(filePath, needle) {
        needle := Trim(needle, " `t`r`n")
        if (needle = "" || !FileExist(filePath))
            return 0

        try
            content := FileRead(filePath, "UTF-8") ; the libraries are UTF-8 (BOM or not)
        catch as err {
            LogError("FindLineInFile could not read " filePath ": " err.Message)
            return 0
        }

        firstAnyMatch := 0
        loop parse, content, "`n", "`r" {
            if InStr(A_LoopField, needle) {
                if (SubStr(Trim(A_LoopField, " `t"), 1, 1) = ":")
                    return A_Index
                if !firstAnyMatch
                    firstAnyMatch := A_Index
            }
        }
        return firstAnyMatch
    }

    ; Open a file that grows at the bottom (logs, the library) at its last line.
    static OpenFileAtEnd(filePath) => this.OpenFileAtLine(filePath, this.CountFileLines(filePath))

    ; Number of lines in a file (1 if missing/unreadable). Used to open a file
    ; "at the bottom" without sending keystrokes.
    static CountFileLines(filePath) {
        if !FileExist(filePath)
            return 1
        try
            content := FileRead(filePath)
        catch
            return 1
        count := 1
        loop parse, content, "`n", "`r"
            count := A_Index
        return count
    }

    ; Process selected text from an edit control
    static ProcessSelectedText(callback) {
        if !IsObject(State.CurrentEdit) {
            return false
        }
        
        EM_GETSEL := 0xB0
        start := 0
        end := 0
        DllCall("SendMessage", "Ptr", State.CurrentEdit.hwnd, "Uint", EM_GETSEL, "Ptr*", &start, "Ptr*", &end)
        
        if start != end {
            text := StrReplace(State.CurrentEdit.Value, "`n", "`r`n")
            selected := SubStr(text, start + 1, end - start)
            A_Clipboard := selected
            word := Trim(A_Clipboard)
            
            if word != "" {
                callback(word)
                return true
            }
        }
        return false
    }
    
    /*
    ; https://www.autohotkey.com/boards/viewtopic.php?f=83&t=139205
    ; Get spelling/grammar suggestions from LanguageTool API
    ; USAGE: 
    ; Get full corrected sentence (default)
    msgbox SpellingGrammarSuggestion("I are going now.")  ; Returns: "I am going now."
    ; Get just the replacement word
    msgbox SpellingGrammarSuggestion("I are going now.", false)  ; Returns: "am"
    ; Works with single words too
    msgbox SpellingGrammarSuggestion("wisard")  ; Returns: "wizard"
    */

    ;====The=Function================================
    Static SpellingGrammarSuggestion(text, returnFullText := true) {
        objReq := ComObject('WinHttp.WinHttpRequest.5.1')
        url := 'https://api.languagetool.org/v2/check'
        postData := 'text=' text '&language=en-US'
        
        objReq.Open('POST', url)
        objReq.SetRequestHeader('Content-Type', 'application/x-www-form-urlencoded')
        objReq.Send(postData)
        
        response := objReq.ResponseText
        
        ; Find all corrections - replacements comes BEFORE offset/length in JSON
        corrections := []
        pos := 1
        
        while (pos := RegExMatch(response, '"replacements":\[\{"value":"([^"]+)"[^\]]*\],"offset":(\d+),"length":(\d+)', &match, pos)) {
            corrections.Push({
                offset: Integer(match[2]),
                length: Integer(match[3]),
                replacement: match[1]
            })
            pos += match.Len
        }
        
        if corrections.Length == 0
            return text
        
        if returnFullText {
            ; Apply corrections in reverse order (so offsets stay valid)
            correctedText := text
            
            ; Sort by offset descending
            Loop corrections.Length - 1 {
                i := corrections.Length - A_Index
                Loop i {
                    if corrections[A_Index].offset < corrections[A_Index + 1].offset {
                        temp := corrections[A_Index]
                        corrections[A_Index] := corrections[A_Index + 1]
                        corrections[A_Index + 1] := temp
                    }
                }
            }
            
            for corr in corrections {
                correctedText := SubStr(correctedText, 1, corr.offset) . corr.replacement . SubStr(correctedText, corr.offset + corr.length + 1)
            }
            
            return correctedText
        }
        else {
            return corrections[1].replacement
        }
    }

    ; Show spelling suggestion in a GUI
    static ShowSpellingSuggestionGui(originalText, suggestion) {
        suggestionGui := Gui("+AlwaysOnTop")
        DpiKeepSize.Watch(suggestionGui)   ; keep its size across monitors with different scales
        suggestionGui.SetFont(Config.LargeFontSize)
        suggestionGui.SetFont(Config.FontColor)
        suggestionGui.BackColor := Config.FormColor
        
        ; Determine width based on text length
        longerText := StrLen(originalText) > StrLen(suggestion) ? originalText : suggestion
        isLongText := StrLen(longerText) > 90
        guiWidth := isLongText ? "w600 " : ""
        
        ; Only show original text for shorter strings
        if !isLongText {
            suggestionGui.Add("Text", "y10", "Original text:")
            suggestionGui.Add("Text", guiWidth "xm y+0", originalText)
            suggestionGui.Add("Text", "xm y+15", "Suggested correction:")
        } else {
            suggestionGui.Add("Text", "y10", "Suggested correction:")
        }
        
        suggestionGui.Add("Text", guiWidth "xm y+0", suggestion)
        
        ; Add buttons
        useSuggestionBtn := suggestionGui.AddButton(" y+20", "Use Suggestion")
        cancelBtn := suggestionGui.AddButton("x+8", "Cancel")
        
        ; Setup events
        useSuggestionBtn.OnEvent("Click", (*) => (
            UI.Controls["ReplacementEdit"].Value := suggestion,
            UIActions.FilterWordLists(),
            suggestionGui.Destroy()
        ))
        
        cancelBtn.OnEvent("Click", (*) => suggestionGui.Destroy())
        suggestionGui.OnEvent("Escape", (*) => suggestionGui.Destroy())
        
        suggestionGui.Show("AutoSize")
        useSuggestionBtn.Focus()
    }

    ; Look up selected text in editor.
    ; The selection is either a line number ("489" or "[AC line 489]"), in which
    ; case we jump straight there, or a chunk of hotstring text, in which case we
    ; locate its line ourselves and then jump. Only if the text can't be found in
    ; the file do we fall back to opening it and driving the editor's Find box.
    static LookupSelectedText(text, editControl, targetFile := "") {
        ; Default to the main hotstring library if no file specified
        if targetFile = ""
            targetFile := Config.HotstringLibrary

        text := Trim(text, " `t`r`n")
        lineNum := 0

        if RegExMatch(text, "^\d{2,}$")
            lineNum := Integer(text)                       ; bare line number
        else if RegExMatch(text, "i)^\[?\h*(AC|BP|DI)?\h*line\h+(\d+)\h*\]?$", &m) {
            lineNum := Integer(m[2])                       ; a pasted "[AC line 489]" tag
            if (m[1] != "")                                ; the tag names its own library
                targetFile := Config.LibraryForSource(StrUpper(m[1]))
        }
        else
            lineNum := this.FindLineInFile(targetFile, text)

        if (lineNum > 0)
            this.OpenFileAtLine(targetFile, lineNum)
        else {
            ; Couldn't resolve a line -- open the file and let the editor find it.
            A_Clipboard := text
            if this._OpenFileAtLineLegacy(targetFile, 1)
                SendInput("^f^v")
            else
                acMsgBox.show("Cannot open " targetFile)
        }

        ; Return focus to edit control
        if IsObject(editControl)
            editControl.Focus()
    }
    
    ; Joins an array of strings with a separator (AHK v2 has no built-in StrJoin)
    static StrJoin(arr, sep) {
        out := ""
        for i, v in arr
            out .= (i > 1 ? sep : "") . v
        return out
    }

    ; Pre-processes clipboard text before hsRegex is applied.
    ; Collapses multi-line continuation-section hotstrings into a single line
    ; so the main hsRegex can parse them.  Handles two forms:
    ;
    ;   Non-f() :   :opts:trig::          (line 1 ends with ::, optional comment)
    ;               (                     (line 2 is opener, optional modifiers)
    ;               content lines
    ;               )                     (closer: first line whose first non-space char is ))
    ;
    ;   f() wrap:   :opts:trig::f("       (line 1 ends with f(", optional comment)
    ;               (                     (line 2 is opener, optional modifiers)
    ;               content lines
    ;               )",params)            (closer: first line whose first non-space char is ))
    ;
    ; Comments only appear on line 1, never on the closer line.
    ; Single-line text or unrecognized forms are returned unchanged.
    static NormalizeFCallText(text) {
        lines := StrSplit(text, "`n", "`r")

        ; Need at least 3 lines (header + opener + closer) to be multiline
        if (lines.Length < 3)
            return text

        firstLine := Trim(lines[1], " `t`r")

        ; Detect which form: f() wrapper or plain hotstring
        isFCall := RegExMatch(firstLine, '^:[^:]*:[^:]+::f\("(\h*;.*)?$')
        isPlain := (!isFCall && RegExMatch(firstLine, '^:[^:]*:[^:]+::(\h*;.*)?$'))

        if (!isFCall && !isPlain)
            return text   ; Not a recognizable multiline opener — return as-is

        ; Line 2 must be the continuation-section opener ( with optional modifiers
        openerLine := Trim(lines[2], " `t`r")
        if !RegExMatch(openerLine, '^\((?:RTrim0?|LTrim0?|Join\S*|C|P\d+|\s)*\s*$')
            return text   ; Line 2 is not a ( opener — bail out

        ; Collect content lines until the closer.
        ; The closer is the first line whose first non-space character is )
        ; Comments only appear on line 1, never on the closer line.
        innerLines  := []
        closerRest  := ""   ; everything after the ) on the closer line
        foundCloser := false

        Loop lines.Length - 2 {
            i := A_Index + 2
            rawLine := RTrim(lines[i], "`r")   ; strip CR; preserve inner whitespace

            ; Any line starting with ) is the closer — never content
            if RegExMatch(rawLine, '^\s*\)([\s\S]*)$', &m) {
                closerRest  := m[1]   ; e.g. ",0,1)  for f() or empty for plain
                foundCloser := true
                break
            }

            innerLines.Push(rawLine)
        }

        if !foundCloser
            return text   ; Malformed — bail out safely

        repl := Utils.StrJoin(innerLines, "`n")

        ; Extract any trailing comment from line 1, being careful not to mistake
        ; a semicolon in the trigger (e.g. :B0X:;rrrr::) for a comment delimiter.
        ; A comment must follow the final ::  with required whitespace before the ;
        ; For f() form:  :opts:trig::f("  — comment would be after f("
        ; For plain form: :opts:trig::    — comment would be after ::
        ; Strategy: find the position of the last :: then look for \h+; after it.
        lastDColonPos := 0
        p := 1
        while RegExMatch(firstLine, '::', &dm, p) {
            lastDColonPos := dm.Pos
            p := dm.Pos + 2
        }
        afterDColon := SubStr(firstLine, lastDColonPos + 2)   ; text after the last ::
        comm      := RegExMatch(afterDColon, '\h+(;.*)$', &mc) ? mc[1] : ""
        cleanFirst := comm ? SubStr(firstLine, 1, StrLen(firstLine) - StrLen(comm) - 1) : firstLine

        if isFCall
            ; Reassemble: :opts:trig::f("content",0,1) ; comment
            ; closerRest starts with " which closes the f(" opening quote
            return cleanFirst . repl . closerRest . (comm ? " " comm : "")
        else
            ; Plain form: :opts:trig::content  (with literal `n in repl)
            return cleanFirst . repl . (comm ? " " comm : "")
    }

    ; Returns true if the replacement text is large enough to warrant big-mode.
    ; Checks line count against Config.AutoBigLineLimit and longest line length
    ; against Config.AutoBigCharLimit.  Both thresholds are user-configurable in INI.
    static ReplNeedsBigMode(replText) {
        lines := StrSplit(replText, "`n")
        if lines.Length > Config.AutoBigLineLimit
            return true
        for line in lines {
            if StrLen(line) > Config.AutoBigCharLimit
                return true
        }
        return false
    }

    ; Initialize the application by checking clipboard content
    static CheckClipboard() {
        ; Save old clipboard content
        State.ClipboardOld := ClipboardAll()
        
        ; Reset state.  Close what State.Reset() calls closed, or a pane left open
        ; last time stays up while the code thinks it is shut (both Control Panels
        ; open at once, the pane's keys dead, Replacement read-only after Symbols).
        UIActions.ShowHideControlPane(false)
        UIActions.ShowHideExamPane(false)
        UI.Controls["ExamButton"].Text := "E&xam"
        if (UI.Controls["SymbolToggle"].Text = "Hide Symbols")
            UIActions.ToggleSymbols()
        State.Reset()
        
        ; Check if the call comes from command line
        global A_Args
        if A_Args.Length > 0 {
            ;MsgBox("Args: " A_Args[1])
            ; Ensure frequency data is loaded synchronously before processing the argument
            WordFrequency.LoadSync()
            
            A_Clipboard := A_Args[1]
            A_Args := []  ; Clear arguments after use
        }
        else {
            ; Check if Suggester Tool or MCLogger are active and clipboard contains a hotstring
            ; Jim regex by AndyNBody
            hsRegex := '(?Jim)^:(?<Opts>[^:]+)*:(?<Trig>[^:]+)::(?:f\("(?<Repl>[^"]*)"(?:\h*,\h*(?<Log>[01]))?(?:\h*,\h*(?<Paste>[01]))?\)|(?<Repl>[\s\S]+?)(?=\h+;|\z))?(?<Comm>\h+;.+)?$'
            clipContent := Trim(A_Clipboard, " `t`n`r")

            ; Check if systray is currently active
            currentClass := ""  ; Initialize as empty
            try currentClass := WinGetClass("A")
            If (currentClass = "Shell_TrayWnd")||(currentClass = "NotifyIconOverflowWindow") {
                ; If systray active, put saved clipboard content back.
                A_Clipboard := State.ClipboardOld
            }
            else if !((WinActive("Hotstring Suggester - Results")
                ||WinActive("MCLogger — Manual Correction Report")
                ||WinActive("Filtered Items — MCLogger Debug Log")
                ||WinActive("Hotstring Library Statistics")
                ||WinActive("AC Analysis Report")) && clipContent != "" && RegExMatch(clipContent, hsRegex)) {
                ; If Suggester/MCL not active or clipboard doesn't contain a hotstring, 
                ; clear clipboard and copy selected text

                A_Clipboard := ""
                Send("^c")
                ClipWait(0.3)
            }
        }

        ; Check for hotstring pattern in clipboard
        clipContent := Trim(A_Clipboard, " `t`n`r")
        ; Normalize multiline f() continuation sections to a single line before regex.
        clipContent := Utils.NormalizeFCallText(clipContent)
        ; Regexes based on those from AndyNBody.
        ; Updated regex: replacement delimited by quotes (allows parens inside replacement),
        ; plus optional <Log> and <Paste> param captures.
        hsRegex := '(?Jim)^:(?<Opts>[^:]+)*:(?<Trig>[^:]+)::(?:f\("(?<Repl>[^"]*)"(?:\h*,\h*(?<Log>[01]))?(?:\h*,\h*(?<Paste>[01]))?\)|(?<Repl>[\s\S]+?)(?=\h+;|\z))?(?<Comm>\h+;.+)?$'
        comRegEx := "i);\h*(?<Freq>WEB\h+FREQ\h+\d+\.\d+)?[\h,|]*(?<Fix>\bFIXES\h*\d+\h*WORDS?\b)?[\h,|]*(?<mCom>.*)$"
        
        ; If clipboard contains a hotstring, parse it
        if RegExMatch(clipContent, hsRegex, &hotstr) {
            UI.Controls["TriggerEdit"].Text := hotstr.Trig
            ; The Options box is the source of truth for the Function box (SyncOptionsUI),
            ; so the two must agree here.  A bare "::trig::repl" (MCLogger, Suggester) has
            ; no options at all; with Function ticked it needs B0X, or the next sync (e.g.
            ; clicking a Beg/Mid/End radio) reads "no B0X" and unticks Function and Log.
            parsedOpts := hotstr.Opts
            isFuncForm := Config.MakeAcFuncByDefault || (InStr(parsedOpts, "B0") && InStr(parsedOpts, "X"))
            if isFuncForm
                parsedOpts := "B0X" StrReplace(StrReplace(parsedOpts, "B0", ""), "X", "")
            UI.Controls["OptionsEdit"].Value := parsedOpts
            UI.Controls["FunctionCheck"].Value := isFuncForm ? 1 : 0
            UI.Controls["PasteCheck"].Value    := 0
            UI.Controls["LogCheck"].Value      := isFuncForm ? 1 : 0  ; log if function
            
            Sleep(200)  ; prevents intermittent error
            
            State.OrigTrigger := hotstr.Trig
            State.TrigNeedle_Orig := hotstr.Trig
            
            hotstr.Repl := Trim(hotstr.Repl, '"')
            ; Normalize LF-only newlines to CRLF so the Edit control displays them correctly.
            ; (NormalizeFCallText joins with `n; the Edit control needs `r`n to show line breaks.)
            hotstr.Repl := StrReplace(hotstr.Repl, "`r`n", "`n")   ; avoid doubling if already CRLF
            hotstr.Repl := StrReplace(hotstr.Repl, "`n", "`r`n")
            UI.Controls["ReplacementEdit"].Text := hotstr.Repl

            ; Populate Log/Paste checkboxes from captured f() params if present.
            ; f() defaults: log=1, paste=0 — only override when explicitly captured.
            if (hotstr.Log != "")
                UI.Controls["LogCheck"].Value := Integer(hotstr.Log)
            if (hotstr.Paste != "")
                UI.Controls["PasteCheck"].Value := Integer(hotstr.Paste)
            
            ; Process the comment to extract only the manual part
            if (hotstr.Comm) {
                ; Use the new regex to parse the comment portion
                if RegExMatch(hotstr.Comm, comRegEx, &comment) {
                    ; Extract the manual part of the comment
                    manualComment := comment.mCom
                    if (manualComment && Trim(manualComment) != "") {
                        UI.Controls["CommentEdit"].Text := Trim(manualComment)
                    } else {
                        UI.Controls["CommentEdit"].Text := ""
                    }
                } else {
                    ; If comment regex doesn't match, use the whole comment (legacy support)
                    UI.Controls["CommentEdit"].Text := Trim(StrReplace(hotstr.Comm, ";", ""))
                }
            } else {
                UI.Controls["CommentEdit"].Text := ""
            }
            
            State.OrigReplacement := hotstr.Repl
            
            ; Beg/Mid/End radios, the Options Reference radios and the Function box all
            ; follow the Options box.  Function was set just above to match it, so this
            ; leaves Log/Paste alone.  (The old code here ticked Middle for options with
            ; no * or ?, which disagreed with the Options box.)
            UIActions.SyncOptionsUI()
            
            ; Determine AC vs BP using the same heuristic as HandleNormalStartup:
            ; more than 2 spaces (3+ words) or a newline in the replacement = boilerplate.
            parsedIsBoilerplate := (StrLen(hotstr.Repl) - StrLen(StrReplace(hotstr.Repl, " ")) > 2)
                                 || InStr(hotstr.Repl, "`n")
            if Config.SeparateLibForBoilerplates && UI.Controls.Has("ACRadio") {
                if parsedIsBoilerplate {
                    UI.Controls["BPRadio"].Value := 1
                    State.LibrarySelection := "BP"
                    State.IsBoilerplate    := 1
                } else {
                    UI.Controls["ACRadio"].Value := 1
                    State.LibrarySelection := "AC"
                    State.IsBoilerplate    := 0
                }
            } else {
                State.IsBoilerplate := parsedIsBoilerplate ? 1 : 0
            }
            
            ; Initialize toggle button text based on replacement content
            UIActions.InitializeToggleButtonText()
            
            ; Always close the Control Pane first (applies to both AC and BP)
            UIActions.ShowHideControlPane(false)
            State.ControlPaneOpen := 0

            if parsedIsBoilerplate {
                ; BP item: close Exam Pane if open, then grow form only if text warrants it.
                if (State.ExamPaneOpen = 1) {
                    UIActions.ShowHideExamPane(false)
                    UI.Controls["ExamButton"].Text := "E&xam"
                    State.ExamPaneOpen := 0
                }
                needsBig := Config.AutoBigReplBox && Utils.ReplNeedsBigMode(hotstr.Repl)
                if needsBig && UI.Controls["SizeToggle"].Text = "Make Bigger"
                    UIActions.ToggleSize()
                else if !needsBig && UI.Controls["SizeToggle"].Text = "Make Smaller"
                    UIActions.ToggleSize()
            } else {
                ; AC item: shrink form if big, then open Exam Pane (if enabled).
                ; Use button text as authoritative source — State.FormBig can desync from it.
                if UI.Controls["SizeToggle"].Text = "Make Smaller"
                    UIActions.ToggleSize()
                if Config.AutoOpenExamPane {
                    UI.Controls["ExamButton"].Text := "&Done"
                    UIActions.ShowHideExamPane(true)

                    Debug("just before UIActions.ExamineWords()")
                    UIActions.ExamineWords(hotstr.Trig, hotstr.Repl)
                    Debug("just after UIActions.ExamineWords()")

                    State.ExamPaneOpen := 1
                }
            }
            
            ; Reset history for add-a-letter feature
            State.TriggerHistory := []
            State.ReplacementHistory := []
            UI.Controls["UndoButton"].Enabled := false
            
            ; Force synchronization for add-a-letter functionality
            UIActions.OnTriggerChanged()
        } else {
            ; Handle normal startup when clipboard doesn't contain a hotstring
            Utils.HandleNormalStartup(A_Clipboard)
        }
        
        ; Reset trigger matches for validation
        State.TriggerMatches := 0
        
        ; Reset undo history
        UI.Controls["UndoButton"].Enabled := false
        State.TriggerHistory := []
        State.ReplacementHistory := []
        SpellMark.Refresh()
        UIActions.ShowHideSideControlPane(false) ; the side Control Panel always opens closed
        
        ; Show UI where the user last left it (or centered, first time / off-screen)
        UI.MainForm.Show(WindowPos.ShowOptions())
        UI.SetInitialFocus()  ; Set focus based on config
    }
        
    ; Handle normal startup when clipboard doesn't contain a hotstring
    static HandleNormalStartup(content) {
        ; Reset IsBoilerplate flag
        State.IsBoilerplate := 0
        
        ; Reset library selection override
        State.LibrarySelection := ""

        ; Optional guard against opening the form with a whole paragraph in it
        ; because that happened to be on the clipboard.  0 = no limit (default),
        ; since boilerplate users paste long text on purpose.
        if (Config.MaxClipLength > 0 && StrLen(content) > Config.MaxClipLength)
            content := ""

        ; Determine if this is boilerplate text or a typo
        if (StrLen(content) - StrLen(StrReplace(content, " ")) > 2) || InStr(content, "`n") {
            ; Likely boilerplate text
            UI.Controls["OptionsEdit"].Text := Config.DefaultBoilerPlateOpts
            UI.Controls["ReplacementEdit"].Value := content
            
            State.IsBoilerplate := 1
            UI.Controls["FunctionCheck"].Value := Config.MakeBpFuncByDefault
            UIActions.ApplyLogPasteDefaults(true)         ; BpLogByDefault / BpPasteByDefault
            
            ; Set BP radio button if dual library support is enabled
            if Config.SeparateLibForBoilerplates && UI.Controls.Has("BPRadio") {
                UI.Controls["BPRadio"].Value := 1
                State.LibrarySelection := "BP"
            }
            
            ; Also add this line to set the label correctly
            UI.Controls["TriggerLabel"].Text := "Trigger String"
            UI.Controls["TriggerLabel"].SetFont(Config.FontColor)
            
            ; Generate acronym from first letters if configured
            if Config.FirstLettersToInclude > 0 {
                initials := ""
                textForAcronym := StrReplace(content, "`n", " ")
                
                Loop Parse, textForAcronym, A_Space, A_Tab {
                    if StrLen(A_LoopField) > Config.MinWordLength {
                        initials .= SubStr(A_LoopField, 1, 1)
                    }
                    
                    if StrLen(initials) = Config.FirstLettersToInclude {
                        break
                    }
                }
                
                initials := StrLower(initials)
                UI.Controls["TriggerEdit"].Value := Config.BoilerplatePrefix initials Config.BoilerplateSuffix
            }
            else {
                UI.Controls["TriggerEdit"].Value := Config.BoilerplatePrefix Config.BoilerplateSuffix
            }
        }
        else if content = "" {
            ; Empty clipboard, clear form
            UI.Controls["OptionsEdit"].Text := ""
            UI.Controls["TriggerEdit"].Text := ""
            UI.Controls["ReplacementEdit"].Text := ""
            UI.Controls["CommentEdit"].Text := ""
            
            UI.Controls["BeginningRadio"].Value := 0
            UI.Controls["MiddleRadio"].Value := 0
            UI.Controls["EndingRadio"].Value := 0
            
            ; Clear library selection when empty
            if Config.SeparateLibForBoilerplates && UI.Controls.Has("ACRadio") {
                UI.Controls["ACRadio"].Value := 0
                UI.Controls["BPRadio"].Value := 0
            }
            UI.Controls["FunctionCheck"].Value := 0
            UI.Controls["PasteCheck"].Value    := 0
            UI.Controls["LogCheck"].Value      := 0

            ; EmptyFormDefaults: start like a new AutoCorrect entry instead
            if Config.EmptyFormDefaults {
                UI.Controls["OptionsEdit"].Text := Config.DefaultAutoCorrectOpts
                UI.Controls["FunctionCheck"].Value := Config.MakeAcFuncByDefault
                UIActions.ApplyLogPasteDefaults(false)    ; AcLogByDefault / AcPasteByDefault
                if Config.SeparateLibForBoilerplates && UI.Controls.Has("ACRadio") {
                    UI.Controls["ACRadio"].Value := 1
                    State.LibrarySelection := "AC"
                }
            }
        }
        else {
            ; Likely a typo/autocorrect entry
            State.IsBoilerplate := 0
            
            ; Set AC radio button if dual library support is enabled
            if Config.SeparateLibForBoilerplates && UI.Controls.Has("ACRadio") {
                UI.Controls["ACRadio"].Value := 1
                State.LibrarySelection := "AC"
            }
            
            if Config.AutoEnterNewEntry = 1 {
                State.TargetWindow := WinActive("A")
                State.OrigTriggerTypo := content
            }
            
            UI.Controls["TriggerEdit"].Value := Trim(StrLower(content))
            UI.Controls["ReplacementEdit"].Value := Trim(StrLower(content))
            UI.Controls["OptionsEdit"].Text := Config.DefaultAutoCorrectOpts
            UI.Controls["FunctionCheck"].Value := Config.MakeAcFuncByDefault
            UIActions.ApplyLogPasteDefaults(false)        ; AcLogByDefault / AcPasteByDefault
        }
        
        ; Ensure replacement field is editable
        UI.Controls["ReplacementEdit"].Opt("-Readonly")
        UI.Controls["AppendButton"].Enabled := true
        
        ; Filter word lists
        UIActions.FilterWordLists()
        
        ; Initialize toggle button text based on replacement content
        UIActions.InitializeToggleButtonText()

        ; Smart size: auto big-mode for BP if text warrants it, shrink for AC/empty.
        if Config.AutoBigReplBox && State.IsBoilerplate {
            needsBig := Utils.ReplNeedsBigMode(UI.Controls["ReplacementEdit"].Text)
            if needsBig && UI.Controls["SizeToggle"].Text = "Make Bigger"
                UIActions.ToggleSize()
            else if !needsBig && UI.Controls["SizeToggle"].Text = "Make Smaller"
                UIActions.ToggleSize()
        } else {
            ; AC or empty: ensure small mode
            if UI.Controls["SizeToggle"].Text = "Make Smaller"
                UIActions.ToggleSize()
        }
    }
}

; =============== WORD LIST (Exam Pane matching) ===============

; The word list lives in memory as one string, "`nword1`nword2`n...`n", plus a
; lowercased copy with identical character positions.  Searching the lowercased
; copy case-sensitively gives the same case-insensitive matches as the old
; Loop Read + InStr version, in a few native InStr() calls per lookup.
; GLOBALS on purpose: reading a big string out of a class property can copy it,
; and a multi-MB copy per InStr() call is exactly the slowdown we're avoiding.
global HH_WordsLower := ""
global HH_WordsOrig  := ""

class WordList {
    static isLoaded := false

    ; Fast (one FileRead + one StrLower), so it's safe to call on demand.  The
    ; globals are assigned only once both strings are complete, so a load that is
    ; interrupted by a Win+H hotkey thread (which then loads it first) is harmless.
    static Load() {
        global HH_WordsLower, HH_WordsOrig
        if this.isLoaded
            return true
        if !FileExist(Config.WordListFile)
            return false
        try txt := FileRead(Config.WordListFile, "UTF-8")   ; UTF-8 (BOM or not): the diacritic entries (café, ...) showed as mojibake under the ANSI default
        catch as err {
            LogError("Could not read word list " Config.WordListFile ": " err.Message)
            return false
        }
        orig  := "`n" Trim(StrReplace(txt, "`r"), "`n") "`n"
        lower := StrLower(orig)
        HH_WordsOrig  := orig
        HH_WordsLower := lower
        this.isLoaded := true
        Debug("WordList loaded: " StrLen(orig) " chars")
        return true
    }

    ; Words matching needle, as "word`nword`n..." (the same format the Exam Pane
    ; boxes always got), with the number of words in &count.
    ;   mode: "whole" | "begin" (*) | "end" (?) | "mid" (*?)
    static Filter(needle, mode, &count) {
        global HH_WordsLower, HH_WordsOrig
        count := 0
        out := ""
        ; A multi-line replacement (boilerplate) can't match a single word -- and
        ; would match ACROSS lines of the in-memory list, so stop here.
        ; A blank needle (FilterWordLists passes " " for an empty box) would match the
        ; space inside every multi-word entry, so it matches nothing instead.
        if (Trim(needle) = "" || InStr(needle, "`n") || InStr(needle, "`r"))
            return ""
        nl := StrLower(needle)
        if (mode = "whole")
            pat := "`n" nl "`n"
        else if (mode = "begin")
            pat := "`n" nl
        else if (mode = "end")
            pat := nl "`n"
        else
            pat := nl
        lead := (mode = "whole" || mode = "begin")   ; pattern starts at the line's leading `n
        len := StrLen(HH_WordsLower)
        start := 1
        while (pos := InStr(HH_WordsLower, pat, true, start)) {
            if lead
                ls := pos + 1
            else    ; right-to-left from pos-1 for the newline that starts this line
                ls := InStr(HH_WordsLower, "`n", true, pos - len - 2) + 1
            le := InStr(HH_WordsLower, "`n", true, ls)
            out .= SubStr(HH_WordsOrig, ls, le - ls) "`n"
            count++
            start := le     ; next match must be on a later line (each word counted once)
        }
        return out
    }
}

; =============== WORD FINDER (wildcard search / anagrams) ===============

; Typed into the Replacement box (single line), these turn the Exam pane's two
; word lists into a search of the Exam pane word list:
;   =pattern   wildcard search.   ?  any one character      *  any run (even none)
;                                 @  any vowel              #  any consonant
;                                 [abc] one of a, b, c      [^abc] none of them
;              Left list: matches in word-list order.  Right list: longest first.
;   ~letters   anagrams.  Left list: words that use all the letters.  Right list:
;              every word of 3+ letters you can make from them, longest first.
;              ? is a blank tile (any letter).
; Matching is case-insensitive and covers whole entries only.
class WordFinder {
    static MaxShow := 2000          ; longest list put in a box (the label has the full count)
    static MinSubWord := 3          ; shortest "words you can make" entry
    static Vowels := "aeiouàáâäãåæèéêëìíîïòóôöõøœùúûü"
    static Consonants := "b-df-hj-np-tv-zçñß"

    static IsQuery(text) {
        text := Trim(text, "`r`n`t ")
        return RegExMatch(text, "^=[^\n]+$") || RegExMatch(text, "^~[\p{L}?]+$")
    }

    ; Called from FilterWordLists on every Replacement change; re-arming restarts the delay.
    static Schedule() {
        static runner := ObjBindMethod(WordFinder, "Run")
        SetTimer(runner, -250)
    }

    static Run() {
        text := Trim(UI.Controls["ReplacementEdit"].Value, "`r`n`t ")
        if !this.IsQuery(text)       ; the box changed back to normal text meanwhile
            return
        this.OpenExamPane()
        if !WordList.Load() {
            this.Show("Word list", "Comparison`nword list`nnot found", 0, "", "", 0)
            return
        }
        if SubStr(text, 1, 1) = "="
            this.Wildcard(SubStr(text, 2))
        else
            this.Anagrams(SubStr(text, 2))
    }

    ; The results only show in the Exam pane, so open it if it is shut.
    static OpenExamPane() {
        if State.ExamPaneOpen
            return
        UI.Controls["ExamButton"].Text := "&Done"
        if UI.Controls["SizeToggle"].Text = "Make Smaller"
            UIActions.ToggleSize()
        UIActions.ShowHideControlPane(false)
        UIActions.ShowHideExamPane(true)
        State.ExamPaneOpen := 1
        UI.MainForm.Show(WindowPos.Keep())
    }

    static Wildcard(pattern) {
        body := this.ToRegex(pattern)
        if (body = "") {             ; e.g. an unclosed [ while still typing
            this.Show("Matches", "", 0, "Longest first", "", 0)
            return
        }
        try words := this.Collect("im)^" body "$")
        catch {
            this.Show("Matches", "", 0, "Longest first", "", 0)
            return
        }
        this.Show("Matches", this.Join(words), words.Length
                , "Longest first", this.Join(this.ByLength(words)), words.Length)
    }

    ; Wildcard pattern -> regex body.  Everything that isn't a wildcard is literal.
    static ToRegex(pattern) {
        out := "", inSet := false
        for ch in StrSplit(pattern) {
            if inSet {               ; [...] passes through as a regex character class
                out .= (ch = "\") ? "\\" : ch
                if (ch = "]")
                    inSet := false
                continue
            }
            if (ch = "?")
                out .= "[^\n]"
            else if (ch = "*")
                out .= "[^\n]*"
            else if (ch = "@")
                out .= "[" this.Vowels "]"
            else if (ch = "#")
                out .= "[" this.Consonants "]"
            else if (ch = "[") {
                out .= "["
                inSet := true
            }
            else
                out .= RegExReplace(ch, "[\\.^$|()+{}\]]", "\$0")
        }
        return inSet ? "" : out
    }

    static Anagrams(letters) {
        letters := StrLower(letters)
        n := StrLen(letters)
        avail := Map(), blanks := 0, letterSet := ""
        for ch in StrSplit(letters) {
            if (ch = "?") {
                blanks++
                continue
            }
            avail[ch] := avail.Get(ch, 0) + 1
            if !InStr(letterSet, ch, true)
                letterSet .= ch
        }
        ; The regex only pre-filters (right letters, right length); the letter
        ; count check below makes it exact.  A blank lets any letter through.
        cls := blanks ? "[^\n ]" : "[" letterSet "]"
        minLen := Min(this.MinSubWord, n)
        exact := [], subs := []
        for word in this.Collect("im)^" cls "{" minLen "," n "}$") {
            if !this.Fits(word, avail, blanks)
                continue
            subs.Push(word)
            if (StrLen(word) = n)
                exact.Push(word)
        }
        this.Show("Anagrams", this.Join(exact), exact.Length
                , "Words in it", this.Join(this.ByLength(subs)), subs.Length)
    }

    ; Can word be spelled from the letters in avail (plus blanks)?
    static Fits(word, avail, blanks) {
        need := avail.Clone()
        for ch in StrSplit(StrLower(word)) {
            if need.Get(ch, 0) > 0
                need[ch] -= 1
            else if blanks > 0
                blanks--
            else
                return false
        }
        return true
    }

    ; Every whole entry of the word list that the regex matches, in list order.
    static Collect(regex) {
        global HH_WordsOrig
        words := []
        pos := 1
        while (pos := RegExMatch(HH_WordsOrig, regex, &m, pos)) {
            if m.Len
                words.Push(m[0])
            pos += Max(m.Len, 1)
        }
        return words
    }

    ; Longest first; equal lengths keep list order.  Buckets, not Sort -- no
    ; callback per comparison, so it stays quick for tens of thousands of words.
    static ByLength(words) {
        buckets := Map(), longest := 0
        for w in words {
            len := StrLen(w)
            if !buckets.Has(len)
                buckets[len] := []
            buckets[len].Push(w)
            longest := Max(longest, len)
        }
        out := []
        loop longest {
            len := longest - A_Index + 1
            if buckets.Has(len)
                for w in buckets[len]
                    out.Push(w)
        }
        return out
    }

    static Join(words) {
        out := ""
        loop Min(words.Length, this.MaxShow)
            out .= words[A_Index] "`n"
        if (words.Length > this.MaxShow)
            out .= "... and " (words.Length - this.MaxShow) " more"
        return out
    }

    static Show(leftName, leftText, leftCount, rightName, rightText, rightCount) {
        UI.Controls["TriggerMatchesEdit"].Value     := leftText
        UI.Controls["TriggerMatchLabel"].Text       := leftName " [" leftCount "]"
        UI.Controls["ReplacementMatchesEdit"].Value := rightText
        UI.Controls["ReplacementMatchLabel"].Text   := rightName " [" rightCount "]"
        UI.Controls["TriggerFreqLabel"].Text        := "Web Freq [-]"
        UI.Controls["ReplacementFreqLabel"].Text    := "Web Freq [-]"
    }
}

; =============== WORD FREQUENCY FUNCTIONALITY ===============

; Raw frequency CSV, lowercased, as "`nword,count`n...`n".  Lets Web Freq be
; answered the moment HH opens, while the Map below is still being built.
; A global for the same reason as HH_WordsLower: no big-string copies per InStr().
global HH_FreqLower := ""

class WordFrequency {
    static wordFreqMap := Map()
    static textLoaded := false
    ; Above this many words, a not-yet-loaded lookup waits for the full Map
    ; instead (one CSV search per word gets slow for very long lists).
    static TEXT_LOOKUP_MAX := 400
    static isLoaded := false
    static isLoading := false
    static EXPECTED_WORD_COUNT := 88916
    ; NOTE: DATA_FILE removed — it used to be initialized at class-parse time via
    ; Config.FrequencyListFile, but class statics are evaluated BEFORE Config.Init()
    ; runs, so any INI customization was silently ignored. We now read
    ; Config.FrequencyListFile directly in LoadWordFrequencies() instead.
    
    ; Initialize word frequency data
    static Initialize() {
        if (!this.isLoaded && !this.isLoading) {
            this.isLoading := true
            Debug("Starting to load word frequency data")
            return this.LoadWordFrequencies()
        }
        return this.isLoaded
    }
    
    ; Load word frequencies from CSV file.
    ; Re-entrancy: the startup load runs on a timer thread, and AHK lets a hotkey
    ; thread (Win+H -> FilterWordLists -> LoadSync) interrupt it.  The interrupting
    ; call then runs this method AGAIN, to completion, before the first one resumes.
    ; So each call builds its own local Map and swaps it in only at the end; the
    ; old version cleared and filled the shared map, and the resumed startup load
    ; then added its remaining lines on top of the finished map (doubled counts).
    ; A resumed load that finds the data already live just stops.
    static LoadWordFrequencies() {
        global HH_FreqLower
        try {
            newMap := Map()
            
            filePath := Config.FrequencyListFile
            Debug("Reading word frequency CSV file: " filePath)
            
            ; Process the file directly from disk, one line at a time
            wordCount := 0
            duplicateCount := 0
            skippedLines := 0
            
            ; Check if file exists
            if (!FileExist(filePath)) {
                LogError("Word frequency file not found: " filePath)
                this.isLoading := false
                return false
            }
            
            ; The file is read and lowercased once, by LoadText(); parse that copy.
            if !this.LoadText() {
                LogError("Could not open word frequency file: " filePath)
                this.isLoading := false
                return false
            }
            newMap.Capacity := 120000   ; pre-size: no rehashing while 100k entries go in
            
            Loop Parse, HH_FreqLower, "`n" {
                ; Interrupted and finished by LoadSync() meanwhile: nothing left to do.
                if this.isLoaded
                    return true
                line := A_LoopField
                
                ; Skip empty lines
                if (line = "")
                    continue
                
                ; Split the line into word and frequency
                commaPos := InStr(line, ",")
                if (commaPos) {
                    word := Trim(SubStr(line, 1, commaPos - 1))
                    freqStr := Trim(SubStr(line, commaPos + 1))
                    
                    ; Skip lines with empty frequencies
                    if (word = "" || freqStr = "") {
                        skippedLines++
                        continue
                    }
                    
                    ; Convert frequency to number
                    if !IsNumber(freqStr) {
                        skippedLines++
                        continue
                    }
                    freq := Number(freqStr)
                    if (freq = 0 && freqStr != "0") {
                        skippedLines++
                        continue
                    }
                    
                    ; (word is already lowercase: the whole file was lowered above)
                    
                    ; Check for duplicates
                    if (newMap.Has(word)) {
                        duplicateCount++
                        ; For duplicates, add the frequencies together
                        newMap[word] += freq
                    } else {
                        ; Add new word
                        newMap[word] := freq
                        wordCount++
                    }
                }
            }
            
            Debug("Word frequency data loaded - Unique words: " wordCount)
            Debug("Duplicate entries found: " duplicateCount)
            Debug("Skipped lines: " skippedLines)
            
            if this.isLoaded        ; an interrupting load finished first; keep its map
                return true
            this.wordFreqMap := newMap ; swap in the complete map in one step
            this.isLoaded := true
            this.isLoading := false
            return true
        }
        catch Error as err {
            LogError("Error loading word frequency file: " err.Message)
            this.isLoading := false
            return false
        }
    }

    ; Add a synchronous loading method to the WordFrequency class
    static LoadSync() {
        Debug("LoadSync called - isLoaded=" this.isLoaded ", isLoading=" this.isLoading)
        if (!this.isLoaded) {
            this.isLoading := true
            result := this.LoadWordFrequencies()
            this.isLoading := false
            this.isLoaded := result
            return result
        }
        return true
    }
    
    ; Calculate total frequency for a list of words
    static CalculateFrequency(wordList) {
        ; Handle empty input
        if (wordList = "") {
            Debug("WordFrequency: Empty word list provided to CalculateFrequency")
            return 0
        }
        
        ; Process word list
        totalFreq := 0
        wordList := Trim(wordList)
        
        ; Count words for debugging
        wordCount := 0
        foundCount := 0
        
        ; Split by newlines
        words := StrSplit(wordList, "`n")
        
        ; Map not built yet (HH opened right after a reload): look each word up in
        ; the raw CSV text instead of waiting seconds for the Map.  Very long lists
        ; still wait for the Map, which is faster for them.
        if (!this.isLoaded) {
            if (words.Length <= this.TEXT_LOOKUP_MAX && this.LoadText()) {
                for word in words {
                    cleanWord := StrLower(Trim(word))
                    if (cleanWord != "")
                        totalFreq += this.TextFreq(cleanWord)
                }
                Debug("WordFrequency: answered from CSV text (Map not ready yet): " totalFreq)
                return totalFreq
            }
            Debug("WordFrequency: Data not loaded when CalculateFrequency was called")
            if (!this.LoadSync()) {
                LogError("Failed to initialize frequency data for calculation")
                return 0
            }
        }
        
        ; Process each word
        for word in words {
            ; Clean the word (remove whitespace)
            cleanWord := Trim(word)
            
            ; Skip empty words
            if (cleanWord = "")
                continue
                
            wordCount++
            
            ; Convert to lowercase for case-insensitive comparison
            cleanWord := StrLower(cleanWord)
            
            ; Look up the word in the frequency map
            if (this.wordFreqMap.Has(cleanWord)) {
                freq := this.wordFreqMap[cleanWord]
                totalFreq += freq
                foundCount++
            }
        }
        
        Debug("WordFrequency: Processed " wordCount " words, found " foundCount " in frequency database")
        Debug("WordFrequency: Total frequency calculated: " totalFreq)
        
        return totalFreq
    }
        
    ; Read the CSV into HH_FreqLower: one FileRead + one StrLower, a few tens of ms.
    ; The global is assigned only when complete, so an interrupted call is harmless.
    static LoadText() {
        global HH_FreqLower
        if this.textLoaded
            return true
        try txt := FileRead(Config.FrequencyListFile)
        catch
            return false
        txt := "`n" Trim(StrReplace(StrLower(txt), "`r"), "`n") "`n"
        HH_FreqLower := txt
        this.textLoaded := true
        return true
    }

    ; Frequency of one lowercase word, straight from the CSV text.  Same rules as
    ; the Map: duplicate rows are summed, rows with a non-numeric count are ignored.
    static TextFreq(w) {
        global HH_FreqLower
        needle := "`n" w ","
        total := 0
        start := 1
        while (pos := InStr(HH_FreqLower, needle, true, start)) {
            s := pos + StrLen(needle)
            e := InStr(HH_FreqLower, "`n", true, s)
            f := Trim(SubStr(HH_FreqLower, s, e - s))
            if IsNumber(f)
                total += Number(f)
            start := e
        }
        return total
    }

    ; Format frequency in millions with 2 decimal places
    static FormatFrequency(freq) {
        return Format("{:.2f}", freq / 1000000)
    }
}

; =============== MAIN PROGRAM ===============

TraySetIcon(A_ScriptDir "\..\Resources\Icons\AhkBluePsicon.ico")
;TrayTip("HotString Helper 2", "Running - Press " Config.HotstringHelperActivationHotkey " to activate", 10)

; Initialize UI components
UI.Init()

; Initialize word frequency data in the background
SetTimer(() => (WordList.Load(), WordFrequency.Initialize()), -500)  ; Start loading x seconds after script startup

; Set up form-specific hotkeys
UI.SetupFormHotkeys()

; Register activation hotkey with a delay
SetTimer(RegisterHotkeyDelayed, -250)  ; x-second delay

; Add this function somewhere appropriate, perhaps near your other helper functions
RegisterHotkeyDelayed() {
    try {
        Hotkey(Config.HotstringHelperActivationHotkey, (*) => Utils.CheckClipboard())
        Debug("Successfully registered activation hotkey after delay: " Config.HotstringHelperActivationHotkey)
    } catch Error as err {
        LogError("Failed to register delayed activation hotkey: " err.Message)
    }
}

; Check command line arguments
if A_Args.Length > 0
    Utils.CheckClipboard()


; Helper functions for conditional error/debug logging.  
; This is not for "End user" purposes, it is for mainstaining the code. 
LogError(message) {
    if (Config.CODE_ERROR_LOG) {
        FileAppend("ErrLog: " formatTime(A_Now, "MMM-dd hh:mm:ss") ": " message "`n", "..\Debug\ac2_error_debug_log.txt")
    }
}
Debug(message) {
    if (Config.CODE_DEBUG_LOG) {
        try {
            FileAppend("Debug: " formatTime(A_Now, "MMM-dd hh:mm:ss") ": " message "`n", "..\Debug\ac2_error_debug_log.txt")
        } catch {
            ; File briefly locked by another instance or external viewer — silently skip
        }
    }
}

If (Config.ACLogAnalyzerHk != "")
    Hotkey(Config.ACLogAnalyzerHk, RunACLogAnalyzer)
RunACLogAnalyzer(*) {
    Run(Config.AcLogAnalyzer) ; Run AutoCorrection Log Analyzer tool.
}

; Register the Control Pane type-ahead letter keys (a-z). They stay inert until the
; Control Pane is open AND a CP button has focus, so they never interfere with typing.
InitCPTypeAhead()

;===============================================================================
#HotIf WinActive(Config.ScriptName) ; AC2, etc, open in editor
|| WinActive(Config.HotstringLibrary) 
|| WinActive("AutoCorrectSystem.ahk" )
|| WinActive("DiacriticHotstrings.ahk" )
|| WinActive("acSettings.ini" )
^s:: ; When you press Ctrl+s, this scriptlet will save the file, then reload it to RAM.  ; hide
{
	Send("^s") ; Save me.
	MsgBox("Reloading...", "", "T0.3")
	Sleep(500)
	Reload() ; Reload me too.
	MsgBox("I'm reloaded.") ; Pops up then disappears super-quickly because of the reload.
}

#HotIf WinActive(Config.HHWindowTitle) ; Only if hh2 window is active.
F1::HelpSystem.ShowHelp() ; Show help for current HH control. ; hide

; Alt+Shift+X toggles the Control Pane -- the keyboard equivalent of right-clicking
; (or Shift+Clicking) the Exam button.  Alt+X alone still toggles the Exam Pane via
; the button's "E&xam" accelerator.
!+x:: ; Opens Control Pane, when HH is active.  ; hide
{
    UIActions.OnExamButtonRightClick()
    ; OnExamButtonRightClick() is a toggle, so only grab focus when we just OPENED
    ; the pane.  Focus is deliberately NOT taken when the pane is opened by mouse,
    ; since the user's hand is already on the mouse in that case.
    if (State.ControlPaneOpen && UI.Controls["ControlButtons"].Length)
        UI.Controls["ControlButtons"][1].Focus()
}

; Control Pane wrap-around navigation.  Windows already handles Up/Down between
; buttons in the group; these two hotkeys only exist at the top and bottom edges,
; where the arrow key would otherwise be a no-op.  Everywhere else CPFocusEdge()
; returns 0, the hotkey doesn't apply, and the keystroke passes through untouched.
#HotIf WinActive(Config.HHWindowTitle) && CPFocusEdge() = -1
Up::UI.Controls["ControlButtons"][UI.Controls["ControlButtons"].Length].Focus() ; Top CP button: wrap to bottom. ; hide

#HotIf WinActive(Config.HHWindowTitle) && CPFocusEdge() = 1
Down::UI.Controls["ControlButtons"][1].Focus() ; Bottom CP button: wrap to top. ; hide

#HotIf

; Reports whether keyboard focus is sitting at an edge of the Control Pane button stack.
; Returns -1 if the FIRST CP button has focus, 1 if the LAST one does, 0 otherwise.
; UI.Controls["ControlButtons"] is built in visual order and already excludes any
; buttons hidden via the [ControlButtons] section of acSettings.ini, so [1] and
; [Length] are always the visible top and bottom buttons.
CPFocusEdge() {
    idx := CPFocusedIndex()
    if !idx
        return 0
    if (idx = 1)
        return -1
    if (idx = UI.Controls["ControlButtons"].Length)
        return 1
    return 0
}

; Returns the 1-based index of the focused Control Pane button, or 0 if focus is
; anywhere else. This is the guard for the letter hotkeys below: when it returns 0,
; the #HotIf criterion is false, the letter hotkeys simply don't exist, and typing
; in the Trigger/Replacement edit boxes is completely unaffected.
CPFocusedIndex() {
    if !State.ControlPaneOpen              ; Pane closed: never claim any keys.
        return 0
    if !UI.Controls.Has("ControlButtons")
        return 0
    btns := UI.Controls["ControlButtons"]
    if !btns.Length
        return 0
    try hFocus := ControlGetFocus("A")
    catch                                  ; No focused control, or window gone.
        return 0
    for index, btn in btns {
        if (hFocus = btn.Hwnd)
            return index
    }
    return 0
}

; Type-ahead: jump to the next Control Pane button whose caption starts with 'letter'.
; The scan always STARTS just below the currently focused button and wraps around, so
; pressing the same letter repeatedly cycles through every button sharing that letter
; (e.g. C walks Configuration Settings Manager -> Conflicting String Locator ->
; Check GitHub for Updates -> Compare Two Versions -> Change Color Theme -> back around).
CPTypeAhead(letter, *) {
    btns  := UI.Controls["ControlButtons"]
    count := btns.Length
    if !count
        return
    start := CPFocusedIndex()              ; 0 means "start scanning from the top"
    Loop count {
        idx := Mod(start + A_Index - 1, count) + 1
        ; Captions carry a leading space as icon padding, so trim before testing.
        caption := Trim(btns[idx].Text, " `t")
        if (SubStr(caption, 1, 1) = letter) {   ; '=' is case-insensitive in v2
            btns[idx].Focus()
            return
        }
    }
    ; No match: leave focus where it is rather than jumping somewhere surprising.
}

; Register a..z as Control Pane type-ahead keys. They are gated by the HotIf criterion,
; so they are inert unless the HH window is active AND focus is on a CP button.
; Called from the auto-execute section.
InitCPTypeAhead() {
    HotIf (*) => (WinActive(Config.HHWindowTitle) && CPFocusedIndex() != 0)
    Loop 26 {
        letter := Chr(96 + A_Index)        ; "a" through "z"
        Hotkey(letter, CPTypeAhead.Bind(letter))
    }
    HotIf                                  ; Reset criterion for anything registered later.
}

class HelpSystem {
    static helpTexts := Map()
    static helpGui := 0
    static helpEdit := 0
    ; Caption of the last-focused Control Pane button, stashed by GetFocusedControl()
    ; and used by ShowHelp() to title the help window. Derived from the live button
    ; text, so it stays correct no matter how captions are reworded.
    static lastButtonCaption := ""
    
    ; Initialize help texts for all controls
    static Init() {
        ; Main edit controls
        this.helpTexts["OptionsEdit"] := "This is the Options edit box.`nOptions control how the hotstring behaves.`n`nCommon options:`n--------------------------`n* = no end character needed`n? = trigger inside other words`nC = case sensitive`n`nRequired for f() function calls:`n--------------------------`nB0 = don't backspace the trigger`nX = Execute code instead of typing.`n`nDon't use below with f() function:`n--------------------------`nSI = send input mode`nSE = send event mode`nKn = set key delay (n is a digit)`nO = omit end char`nR = send as raw`nUsing them won't cause an error, but the f() won't do anything with them.  If you need to use these advanced hotstring options, consider Descolada's _HS() function, here:`nhttps://www.autohotkey.com/boards/viewtopic.php?f=83&t=122865`nBe advised, however, that the _HS() function does not support autocorrection logging, as the f() function does.  "
        
        this.helpTexts["TriggerEdit"] := "This is the Trigger string edit box.`n`nThe text entered here is what will be watched-for and will trigger the hotstring replacement.`n`nFor AutoCorrect entries, this will usually be a misspelled word or word-part.  Or it might be a short phrase with a grammar error.`n`nFor boilerplate template entries, this will be an easy to remember acronym or short string. When multiple lines of text, or more than three words, are selected, and the hotkey is pressed, an acronym is auto-generated from the first letter of the first words. Try it with this paragraph :) Optionally assign a default prefix character in the variables near the top of the code.`n`nWhen making single-word AutoCorrect entries, the number of potential misspellings will be shown in red above the editbox.`n`nPressing Shift+Left jumps to trigger box and moves cursor to home position."
        
        this.helpTexts["ReplacementEdit"] := "This is the Replacement edit box.`n`nThe text entered here will replace the trigger text when the hotstring is activated.`n`nFor AutoCorrect items, this will be a corrected spelling or perhaps a short phrase with corrected grammar, but for boilerplate template items, this will be the actual boilerplate text.`n`nNote: When pressing the 'Spell' button, the string in the Replacement box gets looked-up.   It does not have to be selected first, though you can select a sub-portion of the content if desired.  The 'Look' button expects to find selected text though.`n`nPressing Shift+Right jumps to replacement box and moves cursor to end position.`n`nWord Finder: start the Replacement box with = or ~ to search the Exam pane word list instead (the results fill the two word lists, and the Exam pane opens if it is shut):`n`n=pattern  Wildcard search.`n   ?  any one character`n   *  any run of characters (or none)`n   @  any vowel`n   #  any consonant`n   [abc]  one of a, b or c;  [^abc]  none of them`n   e.g.  =un*able   =c?t   =#@#@#   =*ology`n   Left list: matches A-Z.  Right list: longest first.`n`n~letters  Anagrams.`n   Left list: words that use all the letters.`n   Right list: every word of 3+ letters you can make from them, longest first.`n   ?  is a blank tile (any letter), e.g.  ~retain?`n`nUp to 2000 words are listed; the label shows the full count.  Delete the = or ~ to go back to normal."
        
        this.helpTexts["CommentEdit"] := "This is the Comment edit box.`n`nComments are added to the hotstring as in-line AHK comments. They are useful for documenting what the hotstring does.`n`nFor AutoCorrect items: Web-Frequency totals and Potential Fixes are (optionally) automatically added to the comments.`n`nAuto comments also include a flag for potential misspellings.  If there are fewer than four words, the words are listed.  If more, the number of words is given. Tip: To prevent this flag from being added, delete any words from the Misspells box just before appending."
        
        ; Buttons and checkboxes
        this.helpTexts["SizeToggle"] := "This is the toggle button to make the replacement text area larger or smaller.`n`nThis mostly applies to large boilerplate texts, not autocorrects.`n`nThe amount of width/height increase can be customized in the Settings Manager.`n`nIf the Exam Pane or Control Pane is open, this will close it."
        
        this.helpTexts["SymbolToggle"] := "Toggle button to show special characters: spaces, tabs, and line breaks as visible symbols.`n`nThe symbols used can be customized in the code.  (They can't be in the INI file because they are unicode chars.)`n`nTip: Including a space with the Pilcrow or Dot allows more natural text-wrapping in the Replacement box.`n`nThis mostly applies to large boilerplate texts, not autocorrects."
        
        this.helpTexts["WrapToggle"] := "Toggle button to convert between actual line breaks and literal ``n characters.`n`nClick Unwrap to convert line breaks into literal ``n characters for single-line hotstring format:`n`t::;sig::John Doe``nAutoHotkey User``n555-2345`n`nLeave wrapped to keep actual line breaks for multi-line Continuation Section format:`n`t::;sig::`n`t(`n`tJohn Doe`n`tAutoHotkey User`n`t555-2345`n`t)`n`nBoth formats produce the same result when the hotstring executes. The Continuation Section format is more `"What you see is what you get,`" but the unwrapped format uses only one line of code in your Hotstring Library and can be sorted without breaking them.  The wrap/unwrap functionality is primarily useful for boilerplate template items. It would not be used with f() AutoCorrect items."

        this.helpTexts["FuncHelperButton"] := "Opens or closes the Options Reference pane on the right of the form.`n`nThis button is also the caption of the Options box.  The pane has one radio button per option combination (Plain, B0X, B0X?, B0X*, ...).  Picking one fills the Options box and sets the f() checkbox to match.  It works both ways: typing in the Options box, ticking the Function checkbox, or picking Beginnings/Middles/Endings in the Exam pane moves the radio buttons to match.  Hover a radio button for an explanation of that option with examples."
        this.helpTexts["SideCPToggle"] := "Opens or closes the Control Panel under the Options Reference pane: the same buttons as the Secret Control Panel that Shift+click on Exam opens under the form, with shorter captions (hover one for its full name).`n`nOn the right it fits beside the Exam pane, so both can be open at once.  Only one of the two Control Panels is open at a time: opening either closes the other."
        
        this.helpTexts["FunctionCheck"] := "When checked, your hotstring will be created using the f() function that enables logging, backspace (error-correction) detection, automatic rarefication, and Descolada InputBuffering.`n`nIf this box is checked, `"B0`" and `"X`" hotstring options will be applied, even if they are not included above.`n`nThe `"Paste`" and `"Log`" checkboxes require Function to be enabled. Unchecking Function will also uncheck both.`n`nTip: If you never want function calls by default, set `"MakeAcFuncByDefault`" and/or `"MakeBpFuncByDefault`" to 0 in the `"HotstringHelper`" section of the Settings Manager. Also checkout the BulkFunctionizer script in the Control Pane."
        
        this.helpTexts["LogCheck"] := "When checked, the f() function will log this hotstring's usage to the AutoCorrections log file each time it fires.`n`nLogging is useful for tracking which hotstrings are actively correcting your typos, and for feeding the ACLogAnalyzer and related statistics tools.`n`nWhether it starts ticked for a new entry is set by `"AcLogByDefault`" (AutoCorrect entries) and `"BpLogByDefault`" (boilerplate entries) in the `"HotstringHelper`" section of the Settings Manager.  Unless you change them, Log starts on for AutoCorrect entries and off for boilerplates, since boilerplates are used on purpose and there is nothing to tune.`n`nRequires the `"Function`" checkbox to be enabled. Checking this box will auto-enable Function if it is currently off, and unchecking the Function box will uncheck log and paste.`n`nLogging can be globally disabled via `"EnableLogging`" in the `"ACSystem`" section of the Settings Manager, which overrides this per-hotstring setting.`n`nNote: Log and Paste are (optional) second and third parameters of the f() function.  Log=Yes and Paste=No are the defaults, so when this is the case, the hotstring function call is created without those parameters."
        
        this.helpTexts["PasteCheck"] := "When checked, the f() function will send the replacement text via clipboard paste instead of simulated keystrokes.`n`nThis is useful for large boilerplate entries where keystroke-based sending can be slow or unreliable, especially with special characters or long multi-line text.`n`nFor short AutoCorrect entries, leave this unchecked — paste mode adds a small delay and is unnecessary for brief replacements.`n`nWhether it starts ticked for a new entry is set by `"AcPasteByDefault`" (AutoCorrect entries) and `"BpPasteByDefault`" (boilerplate entries) in the `"HotstringHelper`" section of the Settings Manager.  Both are off unless you change them.`n`nRequires the `"Function`" checkbox to be enabled. Checking this box will auto-enable Function if it is currently off, and unchecking the Function box will uncheck log and paste.`n`nNote: Log and Paste are (optional) second and third parameters of the f() function.  Log=Yes and Paste=No are the defaults, so when this is the case, the hotstring function call is created without those parameters."
        
        this.helpTexts["ACRadio"] := "Selects AutoCorrect (AC) library destination.`n`nWhen `'Separate Libraries for Boilerplates`' is enabled in settings, this radio button overrides the automatic detection and forces the hotstring to be saved to the AutoCorrect library (AutoCorrectHotstrings.ahk).`n`nThe AC button is automatically pre-selected when you select three or fewer words, on one line, and press Win+H.`n`nYou can manually switch to the BP radio button if you want to save an autocorrect entry to the Boilerplate library instead."
        
        this.helpTexts["BPRadio"] := "Selects Boilerplate (BP) library destination.`n`nWhen `'Separate Libraries for Boilerplates`' is enabled in settings, this radio button overrides the automatic detection and forces the hotstring to be saved to the Boilerplate library (PersonalHotstrings.ahk).`n`nThe BP button is automatically pre-selected when you select multiple lines of text or text with more than three words (indicating boilerplate template content), and press Win+H.`n`nYou can manually switch to the AC radio button if you want to save a boilerplate entry to the AutoCorrect library instead."
        
        this.helpTexts["AppendButton"] := "Adds the current hotstring to your library file and makes it immediately active--without restarting the script.`n`nThe new hotstring is registered live via AHK's Hotstring() function, so it works right away. The next time AutoCorrect2 restarts, it will load normally from the library file.`n`nNote that a validation is also done when clicking Append, though the Validation Report is only shown if there is a problem. If there is a problem, the user is given the option to append anyway.`n`nShift+Click:`nCopies to clipboard instead.`n`nCtrl+Click:`nAppends and registers live, but keeps the form open--useful for adding multiple entries in succession without closing HH.`n`nAlt+Click:`nSends hotstring to Suggester Tool.`n`nPressing Enter will also append the new hotstring (live, no restart), but not when the replacement box is focused.  In that case, pressing Enter just types a new line."
        
        this.helpTexts["CheckButton"] := "Validates the hotstring without adding it to your library.`n`nThere is a `'Look up`' button in the Validation report.  Select the hotstring from the report and click button to go to string in library in default editor using Ctrl+F.  If line number is selected, Ctrl+G will be used to goto line number.`n`nDuring validation, several things are checked for, but mostly the trigger is compared to existing library items, checking for conflicts.  The report says which item would stop working and why (it uses the same conflict logic as the Conflicting String Locator tool).  Please see User Manual for further discussion.`n`nIf the new item is only blocked because a shorter item with the same right-most letters is above it (e.g. new :B0X*?:ngiht:: and existing :B0X*?:iht::), an [Append to No-Sort Section] button is offered.  It puts the new item above the shorter one, in the no-sort section, and restarts AutoCorrect2.`n`nIf the new item is the SHORTER one (e.g. new :?:amil:: with existing :?:eamil::), it works at the bottom of the library, but sorting it into the Main List could put it above the longer item and block that one.  The report warns about this, and an [Append + Move Longer to No-Sort] button moves the longer item into the no-sort section, then appends the new item as usual.`n`nNote that a validation is also done when clicking Append, though the Validation Report is only shown if there is a problem."
        
        this.helpTexts["ExamButton"] := "Opens the Exam Pane to analyze the trigger and replacement which is useful for creating multi-match autocorrect entries.`n`nRight-click to access the Secret Control Panel.`n`nIf pane is open, button text will change to `"Done`".`n`nIf the replacement edit box is in big mode, it will be put into small mode before the pane is opened."
        
        this.helpTexts["SpellButton"] := "Uses the free LanguageTool.org's AI to check spelling of the replacement text.  If a suggested correction is found, it will offer to fix the word in the replacement text box.  It will check sentences for grammar mistakes as well.  It works well, but is not perfect.`n`nTip:  If it doesn't correct the grammar of a short phrase, try temporarily making the phrase into a complete sentence, and try again.`n`nIt is okay to select only a part of the text.  If no text is selected, the entire contents of the replacement box will be checked.`n`nNote: Your text is sent to LanguageTools.org for this, so it takes a couple of seconds."
        
        this.helpTexts["LookButton"] := "Looks up selected text in the onboard WordNet dictionary (https://wordnet.princeton.edu/).`n`nRight-click to search the GNU Collaborative International Dictionary of English (GCIDE; https://gcide.gnu.org.ua/) online.`n`nThe Spell button checks only the text in the replacement edit box, but definitions can be looked up for words in the replacement box or in the Misspells or Fixes Exam Pane lists.  HOWEVER the words must be selected with your mouse first.`n`t---> Select word.  Press [Look] button.`n`nNote: It takes several seconds for WordNet to load in the background of AutoCorrect2, which happens automatically each time the script is restarted.`n`nIf the `"ChatGptWordLookup.ahk`" file is #Include'd in AutoCorrect2.ahk, then an [Ask AI] button will appear.  It opens a window where you can send the word to OpenAI with a saved or freeform prompt; the token [word] in a prompt is replaced with the word being looked up.  This can be useful if the word is not found in WordNet or GCIDE.`n`nAs indicated in the onboard message: `"Please note that the OpenAI service is not free.  Also note, kunkel321 (the author of AutoCorrect2.ahk) does not receive any compensation or benefit from your transactions with OpenAI.  I've only added this integration because I use it, and I thought others might like to as well.`" Please see onboard message for more information."
        
        this.helpTexts["CancelButton"] := "Closes the form without saving changes.`n`nThis will also replace the previous clipboard content.`n`nPressing the Esc key will have the same effect."
        
        ; Exam pane controls
        this.helpTexts["LeftTrimButton"] := "Removes one character from the beginning of both trigger and replacement.`n`nGood for use with word-end or word-middle AutoCorrect items. More trimming means it will match (fix) more words, but it also increases the risk of confounding misspellings (discussed in User Manual).`n`nWhen characters are trimmed via the [>>][<<] buttons, the corresponding letters in the blue DeltaString are changed to red."
        
        this.helpTexts["RightTrimButton"] := "Removes one character from the end of both trigger and replacement.`n`nGood for use with word-beginning or word-middle AutoCorrect items. More trimming means it will match (fix) more words, but it also increases the risk of confounding misspellings (discussed in User Manual).`n`nWhen characters are trimmed via the [>>][<<] buttons, the corresponding letters in the blue DeltaString are changed to red."
        
        this.helpTexts["BeginningRadio"] := "Sets the AutoCorrect hotstring to match word beginnings (adds * option).`n`nFor example `"app`" matches:`n-app`n-apple`n-application`n`nBut does not match:`n-zapp`n-snapple`n`nRight-clicking any of the three radio buttons sets them all to unchecked."
        
        this.helpTexts["MiddleRadio"] := "Sets the AutoCorrect hotstring to match anywhere in words (adds *? options).`n`nFor example `"app`" matches:`n-app`n-apple`n-application`n-zapp`n-snapple`n`nRight-clicking any of the three radio buttons sets them all to unchecked."
        
        this.helpTexts["EndingRadio"] := "Sets the AutoCorrect hotstring to match word endings (adds ? option).`n`nFor example `"ap`" matches:`n-zap`n-backstrap`n-ASAP`n`nBut does not match:`n-apple`n-sappling`n`nRight-clicking any of the three radio buttons sets them all to unchecked."
        
        this.helpTexts["UndoButton"] := "Undoes the last trim operation.`n`nShift+Click (or right-click) to reset to original words.`n`nCtrl+Z or Shift+Ctrl+Z also works.`n`nChanges to the radio buttons are not `"remembered`" only trims and text changes are saved for undoing.  When the Win+H hotkey is re-pressed, the undo history is reset.`n`nThe blue/red colorization of the DeltaString is also undone, but if the trigger or replacement boxes were manually edited, the colors will be wrong."
        
        this.helpTexts["TriggerMatchesEdit"] := "Shows words that contain the trigger string based on selected match type.`n`nThese are words that would be erroneously `"mis-corrected`" by this hotstring.  I.e., if you typed the word correctly, the correct spelling would get changed.`n`nThe Web-Frequency total is based on the Kaggle.com list of `'The 1/3 Million Most Frequent English Words on the Web.`' The data is apparently derived from the Google Web Trillion Word Corpus. This offers a metric to whether the to-be-mis-corrected words are high-frequency words.`n`nThe Misspels number is simply the number of words in the list."
        
        this.helpTexts["ReplacementMatchesEdit"] := "Shows words that contain the replacement string, based on selected match type.`n`nThese are words that could potentialy be fixed by this AutoCorrect hotstring.`n`nThe Web-Frequency total is based on the Kaggle.com list of `'The 1/3 Million Most Frequent English Words on the Web.`' The data is apparently derived from the Google Web Trillion Word Corpus. This offers a metric to whether the to-be-fixed words are high-frequency words.`n`nThe Fixes number is simply the number of words in the list.`n`nThe idea is to trim the word and adjust the radio buttons such that the maximum number of words appear in this box, while none appear in the Misspells box.`n`nTip: If a word gets over-trimmed you can check for the best letters to put back by using the Suggester Tool (Alt-Click Append Button).  You'll know if you've trimmed an item too much because it will appear as a frequently-backspaced item on your AutoCorrectionLog analysis report."
        ; Control Panel buttons
        ; Keyed on buttonConfig.name (the stable ini key), NOT on the caption.
        ; This means button captions can be reworded without breaking help lookup.
        for index, buttonConfig in UI.controlButtons {
            switch buttonConfig.name {
                case "OpenLibrary":
                    this.helpTexts["ControlButton_OpenLibrary"] := "Opens your hotstring library file in your configured editor.`n`nThis allows you to directly view and edit all your hotstrings.`n`nScript will attempt to jump to the bottom of the file, where any new hotstrings are likely to be located.`n`nTip:  When adopting a newer version of the AutoCorrectHotstrings.ahk file from https://github.com/kunkel321/AutoCorrect2 it is recommended to use the UniqueStringExtracter tool.  This will allow you to not lose any custom hotstrings that you have, yourself, added.  Also, you'll see any hotstrings that you've manually removed from my working library."
                    
                case "PersonalHotstrings":
                    this.helpTexts["ControlButton_PersonalHotstrings"] := "Opens your PersonalHotstrings.ahk file in your configured editor.`n`nThis button only appears if the file is present.`n`nPersonalHotstrings.ahk is #Include'd by AutoCorrect2.ahk and is the recommended place for your own boilerplate and template hotstrings, keeping them separate from the main AutoCorrectHotstrings.ahk autocorrect library.`n`nBecause it is a separate file, it will not be overwritten when you adopt a newer release of the AutoCorrect2 suite."
                    
                case "ACLog":
                    this.helpTexts["ControlButton_ACLog"] := "Opens the " config.AutoCorrectsLogFile " file.`n`nThis log contains a record of all autocorrections made using the f`(`) function, including whether a correction was backspaced, thus indicating a likely mis-application of the item.`n`nThe date of each logged item is present and separated from the item with a hyphen.`n`n<< = Backspace was pressed within one second.`n-- = Backspace not pressed within one second.`n`nNote: The script can't detect exactly WHAT you backspaced, only that the BS was pressed within one second.  There is, however, a Backspace Context Log that tries to help with figuring this out.`n`nThe AC Log file is analyzed by ACLogAnalyer.  Manually handling the log file is usually not needed.  The reading and writing from it is all automated. `n`nWhen adopting updated releases of the AutoCorrect2 suite, users should keep their own AutoCorrectsLog.txt and MannualCorrectionsLog.txt files.  The purpose of these is to log and analyze your own typing experiences.`n`nTip: If you don't care to ever use the logging features, go to the Config Setting Manager tool and in the ACSystem section, EnableLogging := 1 to 0."
                    
                case "ACLogContinuous":
                    this.helpTexts["ControlButton_ACLogContinuous"] := "Opens the ACLogContinuous.txt file.`n`nThis is the continuous (non-rotating) version of the AutoCorrection Log. Unlike the main log which may be culled over time, this file accumulates all autocorrection entries without truncation.`n`nUseful for reviewing your full autocorrection history over a longer period."
                    
                case "ACAnalyze":
                    this.helpTexts["ControlButton_ACAnalyze"] := "Runs the AutoCorrection Log Analyzer tool.`n`nThis tool analyzes your autocorrection log to identify problematic autocorrect items that you frequently backspace after triggering.`n`nThe hotkey Alt+Ctrl+Shift+Q can also be used to launch this tool.`n`nThe most-frequent errant hotstrings are returned as radio buttons in a report.`n`nSeveral actions can be taken on an item."
                    
                case "BSLog":
                    this.helpTexts["ControlButton_BSLog"] := "Opens the Error Context Log file.`n`nThis log contains detailed context information around autocorrection errors, showing what was typed before and after a problematic correction.`n`nThe context log items are accessed via the ACLogAnaylzer report, to help the user figure out why a particular AutoCorrect entry is problematic.`n`nIt is usually not necessary to access the log directly."
                    
                case "RemovedHS":
                    this.helpTexts["ControlButton_RemovedHS"] := "Opens the RemovedHotstrings.txt file.`n`nThis file keeps track of hotstrings that have been removed in the past.`n`nThis helps prevent the user from inadvertently reintrocuding a hotstring that was found to be problematic in the past.`n`nThe HotstringHelper Validaton mechanism warns the user before appending a previously-removed string to the library.`n`nThe MCLogger will try not to log manual corrections that correspond to a hotstring that has been prevoiusly removed from the library."
                    
                case "MCLog":
                    this.helpTexts["ControlButton_MCLog"] := "Opens the Manual Correction Log file.`n`nThis log contains records of corrections you've made manually, which might be candidates for new autocorrect entries.`n`nThe log is accessed by the Manual Correction Log Anayzer.`n`nIt is usually not necessary to access the log directly.`n`nWhen adopting updated releases of the AutoCorrect2 suite, users should keep their own AutoCorrectsLog.txt and MannualCorrectionsLog.txt files.  The purpose of these is to log and analyze your own typing experiences."
                    
                case "MCLogContinuous":
                    this.helpTexts["ControlButton_MCLogContinuous"] := "Opens the MCLogContinuous.txt file.`n`nThis is the continuous (non-rotating) version of the Manual Correction Log. Unlike the main log which may be culled over time, this file accumulates all manual correction entries without truncation.`n`nUseful for reviewing your full correction history over a longer period."
                    
                case "MCAnalyze":
                    this.helpTexts["ControlButton_MCAnalyze"] := "Runs the Manual Correction Log Analyzer tool.`n`nThis tool helps identify patterns in your manual corrections that might be good candidates for new autocorrect entries.`n`nThe hotkey Win+Ctrl+Shift+Q can also be used to start the analysis process.`n`nIt is recommended to have the logger run in the background, to `"catch`" your manual corrections.`n`nA sophisticated series of events is used for this.  Please see the AutoCorrect2 User Manual."
                    
                case "Report":
                    this.helpTexts["ControlButton_Report"] := "Generates a report showing statistics about your hotstring library.`n`nThis includes counts of different types of autocorrect entries and the total number of potential word fixes.`n`nThe total `"Web Frequency`" total is given, though anaylyzing this total number is less imporant that anaylyzing the WF of particular individual hotstrings."

                case "SettingsMan":
                    this.helpTexts["ControlButton_SettingsMan"] := "Runs the AutoCorrect2 Settings Manager Tool, which is a GUI-based tool for edting the user config initialization file, `"acSettings.ini`"."
                    
                case "SettingsDash":
                    this.helpTexts["ControlButton_SettingsDash"] := "Opens the Settings Dashboard, a friendlier companion to the Settings Manager.`n`nIt is still under construction.  Until it's ready, use the Settings Manager."

                case "Suggester":
                    this.helpTexts["ControlButton_Suggester"] := "Launches the Hotstring Suggester tool.`n`nThis tool helps generate related hotstrings based on an existing entry.  It is useful for creating variations of a hotstring.  When creating a mult-match word middle AutoCorrect item via trimming the ends, it is possible to over-trim.  The Suggester tool helps you choose which letter to put back--that's why it was made.`n`nThe Suggester tool is usually accessed via Alt+Clicking the Append button, or via the ACLogAnalyer report, though you can run it directly, and type/paste in a hotstring."
                    
                case "HsAnalyzer":
                    this.helpTexts["ControlButton_HsAnalyzer"] := "Launches the Hotstring Analyzer tool.`n`nThis tool scans your AutoCorrectHotstrings.ahk file and analyzes each hotstring for potential issues, classifying problems such as adjacent transpositions, dropped letters, suffix intrusions, homophones, wrong verb forms, and more.`n`nA timestamped report is generated in the Debug\ folder upon completion.`n`nUseful for auditing your library and identifying entries that may be poorly formed or misclassified."
                    
                case "HsAuditor":
                    this.helpTexts["ControlButton_HsAuditor"] := "Runs the Hotstring Auditor: it simulates AutoHotkey's firing order for every one of the 246,000 words in the word list against BOTH libraries (PersonalHotstrings.ahk then AutoCorrectHotstrings.ahk, the include order) and reports:`n`n1a. real words silently turned into non-words (definite defects)`n1b. real words turned into other real words (review -- many are intentional, e.g. defence -> defense)`n1c. the rules responsible, ranked by how much web-frequency they damage`n2. duplicate trigger+options`n3. no-op rules`n4. unreachable rules (an earlier rule always wins)`n5. dead nullifiers (nothing would have broken that word)`n6. replacements that cannot produce a real word at the position the rule's options put them`n`nTakes about 15 seconds; the report opens as Data\HotstringAudit.txt.  Unlike the Conflicting String Locator, which compares rules to each other by pattern, this one measures what actually happens to real words -- including whether a nullifier really protects a word (it must come BEFORE the rule it protects)."

                case "ExtractMisspellings":
                    this.helpTexts["ControlButton_ExtractMisspellings"] := "Launches the Extract Potential Misspellings tool.`n`nThis tool scans your AutoCorrectHotstrings.ahk file and generates a list of words that may be inadvertently misspelled by your autocorrect entries.`n`nThe tool looks for comments containing 'but misspells' and extracts those flagged words.`n`nYou can configure whether to include definitions and line numbers, making it easy to review and decide if any autocorrect entries should be removed to avoid misspelling words relevant to your work. The config options are in the .ahk file."

                case "TypoInvaders":
                    this.helpTexts["ControlButton_TypoInvaders"] := "Not really a `"Tool`" per se.  TypoInvaders is a retro-style video game. Instead of scrolling back and forth to aim, you correctly type the word that is the replacement for the given typo.  See in-line settings in the .ahk code."

                case "ConflictLocator":
                    this.helpTexts["ControlButton_ConflictLocator"] := "This runs an INTRA-script scan, checking for hotstrings in the main part of your " Config.HotstringLibrary " file that might conflict with each other. A report document is created in the \Data\ folder and the report is opened upon completion of the scan.  It uses the same algorithms as the validiy tool.  It is thorough and is slow.  Please see AutoCorrect2 User Manual for more information."

                case "Updater":
                    this.helpTexts["ControlButton_Updater"] := "Launches the Updater tool, which checks the AutoCorrect2 GitHub repository for newer versions of the suite files, shows what changed (the commit messages), and lets you pick which files to update.`n`nYour own files are never overwritten: acSettings.ini gets any new settings added without changing your values, and your hotstring library is merged -- your own additions, edits and deletions are kept, and you review the result before anything is written.`n`nOld copies are saved in the Backup folder first, so an update can be undone from the Updater.  Files you leave unticked are offered again next time."
                    
                case "LibraryMerge":
                    this.helpTexts["ControlButton_LibraryMerge"] := "Opens the Library Merge tool, which merges a newer version of the AutoCorrect library into yours without losing your own changes.`n`nThe Updater already does this when you choose Merge, so this is for when you saved GitHub's library as a copy instead, or got a newer library some other way (a manual download, GitHub Desktop).`n`nYour additions, edits and deletions are kept, and the newer library's added, changed and removed rules are applied.  Rules changed on both sides are shown for you to choose.  Your library is backed up first, and the merge can be undone from the Updater."

                case "BulkFunctionizer":
                    this.helpTexts["ControlButton_BulkFunctionizer"] := "This is for users who want to apply f() functions to multiple plain hotstrings at once, or to update the`n`n`"Web Freq | Fixes X Words`" metrics.`n`nThis tool is also for users who do not want their AutoCorrect items embedded in the f() function calls, so want to remove them.`n`nThe `"BulkFunctionizer`" tool adds or removes them."

                case "HotkeyHub":
                    this.helpTexts["ControlButton_HotkeyHub"] := "Launches the AC2 Hotkey Reference tool.`n`nThis tool scans your running AutoHotkey scripts and displays all defined hotkeys in a filterable, sortable ListView.`n`nColumns show the Hotkey, its Action/description, the Context it applies in, and which Script it came from.`n`nYou can filter the list by typing in the search box, and export the full list to a printable HTML file.`n`nThe tool reads hotkey definitions from the running scripts and from acSettings.ini.`n`nThere are several user config options and a list of files to skip in the Tools\HotkeyHub.ahk file.  Recenter versions add the apbility to display apps on your computer and hotkey filtering options."

                case "OpenFolder":
                    this.helpTexts["ControlButton_OpenFolder"] := "Opens the AutoCorrect2 root folder in your preferred file manager.`n`nBy default, Windows Explorer is used as the fallback.`n`nTo use a different file manager (XYplorer, Directory Opus, xplorer², etc.), set the full path to its executable in the [Files] section of acSettings.ini:`n  FileManagerPath=C:\Program Files\XYplorer\XYplorer.exe`nTip: Just use the Settings Manager tool.`nIf the path is left blank, or the specified exe is not found, Windows Explorer will be used automatically."

                case "GitHub":
                    this.helpTexts["ControlButton_GitHub"] := "Opens the GitHub repository for this tool, in your default web browswer."
                    
                case "Theme":
                    this.helpTexts["ControlButton_Theme"] := "Opens the Color Theme Integrator customization tool.`n`nThis allows you to change the colors of the HotstringHelper interface (as well as other apps) to match your preferences.  See the ColorThemeIntegrator.ahk code to customize which apps (other than these in the AutoCorrect2 repository) should get colorized."

                default:
                    ; Buttons from #Include modules bring their own help text.
                    if buttonConfig.HasOwnProp("help")
                        this.helpTexts["ControlButton_" buttonConfig.name] := buttonConfig.help
            }
        }
    }
    
    ; Name of the control whose help is on screen ("" = the general text).
    static pollFn := ""
    
    ; F1 / the "?" button.  The help window stays open and follows keyboard focus:
    ; Tab (or click) to another control and its help replaces the current text.  Calling
    ; this while the window is already open just refreshes it.
    static ShowHelp(showGeneral := false) {
        focused := this.GetFocusedControl()
        if !IsObject(this.helpGui)
            this._BuildWindow()
        this._SetContent(showGeneral ? "" : focused)
        ; NoActivate: keep keyboard focus on the main form, so Tab keeps working.
        this.helpGui.Show("NoActivate")
        
        ; Poll focus.  Cheap, and avoids hooking every control's Focus event.
        ; "?" (showGeneral): remember where focus is, so the poll does not
        ; immediately swap the general text for that control's.
        this.lastPolled := focused
        if (this.pollFn = "")
            this.pollFn := ObjBindMethod(this, "_Poll")
        SetTimer(this.pollFn, 150)
    }
    
    static lastPolled := ""
    static _Poll() {
        if !IsObject(this.helpGui) {
            SetTimer(this.pollFn, 0)
            return
        }
        ; The main form was hidden (Esc, Cancel, Append...): the help goes with it.
        if !DllCall("IsWindowVisible", "Ptr", UI.MainForm.Hwnd) {
            this.CloseHelp()
            return
        }
        ; GetFocusedControl() is "" while focus is in the help window itself (or on a
        ; control with no name), so the text stays put while the user reads/scrolls it.
        name := this.GetFocusedControl()
        if (name = "" || name = this.lastPolled)
            return
        this.lastPolled := name
        this._SetContent(name)
    }
    
    static CloseHelp() {
        if IsObject(this.helpGui) {
            this.helpGui.Destroy()
            this.helpGui := 0
        }
        if (this.pollFn != "")
            SetTimer(this.pollFn, 0)
    }
    
    ; Create the window once; _SetContent() swaps title and text afterwards.
    static _BuildWindow() {
        this.helpGui := Gui("AlwaysOnTop", "HotString Helper Help")
        DpiKeepSize.Watch(this.helpGui)   ; keep its size across monitors with different scales
        this.helpGui.SetFont("s10", "Courier New")
        fontColor := Config.FontColor != "" ? "c" SubStr(Config.FontColor, -6) : ""
        this.helpGui.SetFont(fontColor)
        this.helpGui.BackColor := Config.FormColor
        
        ; Selectable text styled as a label.  Fixed height with a scrollbar (the old
        ; auto-height box would need rebuilding for every control's text length).
        this.helpEdit := this.helpGui.Add("Edit", "w500 r18 +VScroll ReadOnly -E0x200 -WantReturn -TabStop Background" Config.FormColor)
        
        closeBtn := this.helpGui.AddButton("Default", "Close")
        closeBtn.OnEvent("Click", (*) => this.CloseHelp())
        this.helpGui.OnEvent("Escape", (*) => this.CloseHelp())
        this.helpGui.OnEvent("Close",  (*) => this.CloseHelp())
        
        ; First position: just right of the main form, so neither covers the other.
        this.helpGui.Show("Hide")
        this.helpGui.GetPos(, , &hw, &hh)
        WinGetPos(&mx, &my, &mw, &mh, UI.MainForm.Hwnd)
        hx := mx + mw + 8
        if (hx + hw > A_ScreenWidth)          ; no room on the right: try the left
            hx := mx - hw - 8
        if (hx < 0)                           ; no room anywhere: overlap, offset a little
            hx := mx + 40
        this.helpGui.Move(hx, my)
    }
    
    ; Put the help for one control (or the general text, for "") into the window.
    static _SetContent(focusedControl) {
        ; Determine if panes are visible by checking if controls are visible
        examPaneVisible := UI.Controls["DeltaStringBlue"].Visible
        controlPaneVisible := UI.Controls["ControlPanelLabel"].Visible
        
        ; Determine help text based on focused control
        if focusedControl && this.helpTexts.Has(focusedControl) {
            ; Title the window from the button's own caption rather than a lookup table.
            ; One less thing to keep in sync when a button gets renamed.
            if InStr(focusedControl, "ControlButton_") {
                if (this.lastButtonCaption != "")
                    helpTitle := "Help for '" this.lastButtonCaption "' button"
                else
                    helpTitle := "Help for Control Panel Button"
            } else if (SubStr(focusedControl, 1, 9) = "OptRadio_") {
                helpTitle := "Help for the '" SubStr(focusedControl, 10) "' option"
            } else {
                helpTitle := "Help for " focusedControl
            }
            
            helpText := this.helpTexts[focusedControl]
        } else {
            helpTitle := "HotString Helper Help"
            helpText := "This is the Hotstring Helper 2.0 main window.`n`nUse this tool to create and analyze hotstrings for AutoCorrect2. Some of the functionality is for making AutoCorrect items, and some is for making boilerplate template items.`n`nPress F1 while focusing on a specific control (button, box, etc.) for more help and tips.  Press Tab to move between controls or Shift+Tab to move backwards.  This allows you to highlight buttons without actually pressing them.`n`nGet the latest AutoCorrect2 suite from https://github.com/kunkel321/AutoCorrect2`n`nMost of the user configurarion settings can be changed with the SettingsManager.exe tool in the Tools\ folder (also accessible in the Control Pane)."
            
            If (examPaneVisible)
                helpText .= "`n`n------------------`nAt the bottom is the `"Exam Pane.`"`n`nThe Blue text is the Delta String and shows which parts of the trigger /replacement are unique vs. which parts are shared.`n`nFor example:`ncrea[s|t]ion shows:`tcreasion ---> creation.`nt[eh|he] shows:`t`tteh ---> the.`n[sp|ps]ych shows:`tspych ---> psych.`n`n`"Misspells`" shows the number of matches for the trigger string.  These are the words that will get erroneously mis-corrrected.  `"Fixes`" shows the number for the replacement, which is the list of words that will be corrected by the given hotstring.  Our goal, is to have many matches and no misspells.`n`nThe `"Web Frequency`" is expressed in millions, and is the number of total matches on the internet, for the list of words.  The frequency data is derived from the Google Web Trillion Word Corpus (Credit: Racheal Tatman, Kaggle.com).  The word list and CSV file are in the Data\ folder. "
                
            If (controlPaneVisible)
                helpText .= "`n`n------------------`nAt the bottom is the `"Control Panel.`"`n`nIt contains buttons to launch several script-related tools and other things.  Some items are only shown conditionally.  The bottom `'Suggester`' and `'Color Theme`' buttons are only displayed if the corresponding apps are present in the AutoCorrect2 folder.  The log-related buttons are only displayed if logging is enabled in the Core\acSettings.ini file.`n`nThe icons are not compiled.  They are in the Resources\Icons\ folder. Most are from icons8.com"
        }
        
        this.helpGui.Title := helpTitle
        this.helpEdit.Value := helpText
    }
            
    ; Get the name of the currently focused control
    static GetFocusedControl() {
        ; First check main controls
        for ctrlName, ctrl in UI.Controls {
            try {
                if ctrl.Focused {
                    return ctrlName
                }
            } catch {
                ; Skip controls that don't support Focused property
                continue
            }
        }
        
        ; Then check Control Panel buttons.
        ; ControlButtons and ControlButtonNames are parallel arrays, so the focused
        ; button's index gives us its stable ini name directly -- no caption matching.
        ; The caption is also stashed so ShowHelp() can title the window with whatever
        ; the button currently says, which keeps titles in sync if captions are reworded.
        if UI.Controls.Has("ControlButtons") && IsObject(UI.Controls["ControlButtons"]) {
            for index, button in UI.Controls["ControlButtons"] {
                try {
                    if button.Focused {
                        ; Strip the leading icon-padding space and any trailing hotkey
                        ; hint (e.g. "!^+Q") so the caption reads cleanly in a title bar.
                        caption := Trim(button.Text, " `t")
                        this.lastButtonCaption := RegExReplace(caption, "\s+[!^+#][^\s]*$", "")
                        return "ControlButton_" UI.Controls["ControlButtonNames"][index]
                    }
                } catch {
                    continue
                }
            }
        }
        ; Side copy of the Control Panel: same help entries, keyed by the same names.
        if UI.Controls.Has("SideCPButtons") {
            for index, button in UI.Controls["SideCPButtons"] {
                if button.Focused {
                    this.lastButtonCaption := Trim(button.Text, " `t")
                    return "ControlButton_" UI.Controls["SideCPNames"][index]
                }
            }
        }
        return ""
    }
}

; Factory function for RegisterHotstringLive.
; Creates a hotstring callback that genuinely closes over the replacement string by value.
; A standalone function (not a method) is required so that 'r' is a true local,
; ensuring the lambda captures the correct value even on the first post-restart call.
_MakeFuncHS(r, l := 1, p := 0) {
    if (l = 1 && p = 0)
        return (*) => f(r)
    else if (l = 0 && p = 0)
        return (*) => f(r, 0)
    else if (l = 0 && p = 1)
        return (*) => f(r, 0, 1)
    else
        return (*) => f(r, 1, 1)
}

; In UI.Init() function, add after UI._SetupEventHandlers():
HelpSystem.Init()
