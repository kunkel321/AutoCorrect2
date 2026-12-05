;===============================================================================
; HOTSTRING CONFLICTS -- shared conflict engine for the AutoCorrect2 suite
; Author: kunkel321
; Tool used: Claude AI
; Updated: 12-05-2026
;===============================================================================
; Used by Tools\ConflictingStringLocator.ahk (whole-library scan) and by the
; HotstringHelper "Check" / "Append" validity test in Core\AutoCorrect2.ahk.
; Fix the logic HERE, not in a per-script copy.
;
; Item objects (from ParseItem / NewItem) have these fields:
;   opts, trig, line, lib ("BP"/"AC"/"DI"), index (line number), ord (load order),
;   cs (case-sensitive), star (*), q (?), repl, hasRepl, blocker, reset (Z),
;   inNoSort, canon / canonFx (option sets for duplicate tests)
;
; Firing model used by AnalyzePair:
;   - An item with * fires on the last letter of its trigger.
;   - An item without * fires on the end character typed after its trigger.
;   - An item without ? only matches at the start of a word (after an end character).
;   - When two items fire on the same keystroke, the one loaded first wins.
;     Load order: PersonalHotstrings (BP), then AutoCorrectHotstrings (AC),
;     then DiacriticHotstrings (DI), and top to bottom inside each file.
;===============================================================================

class HsConflict {
	static EndChars := "-()[]{}':;`"/\,.?!`n`s`t"   ; AHK's default hotstring end characters
	static HsRegex := "i):(?P<Opts>[^:]+)*:(?P<Trig>[^:]+)"
	static OptTokenRegex := "i)(B0?|C[01]?|K-?\d+|O0?|P\d+|R0?|S[IEP]|T0?|X0?|Z0?|\*0?|\?0?)"

	; "C" makes a hotstring case-sensitive, but "C0" and "C1" are both case-INsensitive.
	; A pair is only compared case-sensitively when BOTH items have C.  If only one has C,
	; the other still matches every casing, so the pair remains a genuine conflict.
	static IsCaseSensitive(opts) => RegExMatch(opts, "i)C(?![01])") ? true : false
	static TrigEq(a, b, cs) => cs ? (a == b) : (a = b)
	static IsEndChar(ch) => (ch != "") && InStr(this.EndChars, ch, true)
	static Loc(item) => item.lib " " item.index
	static StarOnly(item) => item.star && !item.q
	static QOnly(item) => item.q && !item.star

	; The options as a sorted set, so ":*?:" and ":?*:" count as the same options.
	; ignoreFx drops B0 and X, which only say HOW the item replaces (f() mechanics),
	; not WHEN it fires.
	static CanonOpts(opts, ignoreFx := false) {
		list := "", pos := 1
		while (pos := RegExMatch(opts, this.OptTokenRegex, &m, pos)) {
			pos += m.Len
			t := StrUpper(m[0])
			if ignoreFx && ((t = "B0") || (t = "X"))
				continue
			list .= (list = "" ? "" : "`n") t
		}
		return (list = "") ? "" : StrReplace(Sort(list), "`n", " ")
	}

	; Works out what an item leaves on screen when it fires.
	; Returns false if that can't be told (for example, an X item that calls something other than f()).
	static GetReplacement(opts, trig, rest, &repl) {
		repl := ""
		if InStr(opts, "X") {
			if RegExMatch(rest, '^\s*f\("((?:[^"``]|``.)*)"', &m) {
				repl := m[1]
				return true
			}
			return false
		}
		r := Trim(RegExReplace(rest, "\s+;.*$"), " `t")
		if (r != "") {
			repl := r
			return true
		}
		if RegExMatch(opts, "i)B0") {   ; protective "blocker" item: leaves the typed word as it is
			repl := trig
			return true
		}
		return false
	}

	;---------------------------------------------------------------------------
	; #Hotstring Z tracking.  With Z on, the recognizer is reset after a hotstring
	; fires, so a longer trigger that was being typed can't complete.
	;---------------------------------------------------------------------------

	; Applies one line's "#Hotstring Z" / "#Hotstring Z0" to the running state.
	static ApplyHotstringDirective(t, zOn) {
		if !RegExMatch(t, "i)^#Hotstring\s+(.*)$", &m)
			return zOn
		opts := Trim(RegExReplace(m[1], "\s+;.*$"))
		if RegExMatch(opts, "i)^(EndChars|NoMouse)")
			return zOn
		if RegExMatch(opts, "i)Z(0?)", &zm)
			return (zm[1] != "0")
		return zOn
	}

	; Runs every #Hotstring directive in a file, starting from state zOn.
	static WalkDirectives(path, zOn) {
		if !FileExist(path)
			return zOn
		for raw in StrSplit(FileRead(path, "UTF-8"), "`n") {
			t := Trim(raw, " `t`r")
			if (SubStr(t, 1, 1) = "#")
				zOn := this.ApplyHotstringDirective(t, zOn)
		}
		return zOn
	}

	; Follows the main script's #Include lines in order and returns a Map of
	; tag -> the Z state at the top of that library.
	;   libs        - array of {tag, name, path} (name = file name found on the #Include line)
	;   extraFiles  - Map of other included file names whose directives also count
	;                 (e.g. "AutoCorrectSystem.ahk" -> its path)
	; A library not found on any #Include line gets no entry; callers should then
	; carry the state on from the previous library.
	static ZStartStates(mainScript, libs, extraFiles := "") {
		starts := Map()
		z := false   ; AHK's default: no reset after a hotstring fires
		if !FileExist(mainScript)
			return starts
		for raw in StrSplit(FileRead(mainScript, "UTF-8"), "`n") {
			t := Trim(raw, " `t`r")
			if (SubStr(t, 1, 1) != "#")
				continue
			if !RegExMatch(t, "i)^#Include\b") {
				z := this.ApplyHotstringDirective(t, z)
				continue
			}
			inc := RegExReplace(t, "\s+;.*$")
			handled := false
			for lib in libs {
				if (lib.name != "") && InStr(inc, lib.name) {
					starts[lib.tag] := z
					z := this.WalkDirectives(lib.path, z)
					handled := true
					break
				}
			}
			if !handled && IsObject(extraFiles) {
				for name, path in extraFiles {
					if InStr(inc, name) {
						z := this.WalkDirectives(path, z)
						break
					}
				}
			}
		}
		return starts
	}

	;---------------------------------------------------------------------------
	; Reading library lines
	;---------------------------------------------------------------------------

	; Finds the ACitemsStartAt / ACitemsEndAt / NoSortItemsEndAt marker lines.
	; insertAt is where items moved into the no-sort section go: just below the
	; last code line above the NoSortItemsEndAt marker.
	static FindMarkers(lines) {
		mk := {startAt: 1, endAt: lines.Length, noSortEnd: 0, insertAt: 0}
		for n, raw in lines {
			if !RegExMatch(raw, "i)^\s*(ACitemsStartAt|ACitemsEndAt|NoSortItemsEndAt)\s*:=\s*A_LineNumber\s*(?:([+-])\s*(\d+))?", &mm)
				continue
			off := (mm[2] = "") ? 0 : ((mm[2] = "-") ? -Integer(mm[3]) : Integer(mm[3]))
			switch mm[1], false {
				case "ACitemsStartAt":
					mk.startAt := n + off
				case "ACitemsEndAt":
					mk.endAt := n + off
				case "NoSortItemsEndAt":
					mk.noSortEnd := n + off
					k := n - 1
					while (k > 0) && RegExMatch(lines[k], "^\s*(;.*)?\r?$")
						k--
					mk.insertAt := k + 1
			}
		}
		return mk
	}

	; Parses one library line.  Returns 0 if it isn't a hotstring definition.
	;   libOrder  - 1 for BP, 2 for AC, 3 for DI (include order)
	;   zOn       - the #Hotstring Z state in effect at this line
	;   marks     - from FindMarkers (or {noSortEnd: 0} for files without markers)
	static ParseItem(line, n, tag, libOrder, zOn, marks) {
		if !RegExMatch(line, this.HsRegex, &match)
			return 0
		opts := match.Opts, trig := match.Trig
		afterTrig := match.Pos("Trig") + match.Len("Trig")
		if (SubStr(line, afterTrig, 2) != "::")
			return 0
		rest := SubStr(line, afterTrig + 2)
		hasRepl := this.GetReplacement(opts, trig, rest, &repl)
		emptyAction := (Trim(RegExReplace(rest, "\s+;.*$"), " `t") = "")
		blocker := !InStr(opts, "X") && RegExMatch(opts, "i)B0") && emptyAction
		inNoSort := marks.noSortEnd && (n < marks.noSortEnd)
		return this.NewItem(opts, trig, repl, hasRepl, blocker, zOn, tag, n, libOrder * 1000000 + n, inNoSort, line)
	}

	; Builds an item from its parts.  Also used for a proposed (not yet written) hotstring.
	static NewItem(opts, trig, repl, hasRepl, blocker, zOn, tag, index, ord, inNoSort, line) {
		reset := RegExMatch(opts, "i)Z(0?)", &zm) ? (zm[1] != "0") : zOn
		return {
			opts: opts,
			trig: trig,
			cs: this.IsCaseSensitive(opts),
			star: RegExMatch(opts, "\*(?!0)") ? true : false,   ; *0 turns * off
			q: RegExMatch(opts, "\?(?!0)") ? true : false,      ; ?0 turns ? off
			repl: repl,
			hasRepl: hasRepl ? true : false,
			blocker: blocker ? true : false,
			reset: reset ? true : false,
			line: line,
			index: index,
			lib: tag,
			ord: ord,
			inNoSort: inNoSort ? true : false,
			canon: this.CanonOpts(opts),
			canonFx: this.CanonOpts(opts, true)
		}
	}

	;---------------------------------------------------------------------------
	; Pair analysis
	;---------------------------------------------------------------------------

	; Compares two items.  Returns 0 when the pair is fine, otherwise a finding:
	;   {kind, msg, a, b, why, partial}
	;   kind     "Dup" | "Order" | "Dead" | "Redundant"
	;            | "Fragile" (only when fragile = true): both work now, but only because
	;              the longer item b is above the shorter item a.  If a sort puts a above
	;              b, b is blocked.  (Pairs like :?:eamil::email above :?:amil::male.)
	;   b        the item that is hurt (never fires / can be deleted / must move)
	;   a        the item that causes it
	;   why      for Dead: "noZ" (a fires partway through b and there's no Z reset),
	;            "same" (same trigger, a fires first), "first" (a fires first while b
	;            is being typed); "" otherwise
	;   partial  "" | "mid" (b still works in the middle of words)
	;            | "case" (b still works for other capitalizations)
	; ignoreFx:  B0 and X don't count when deciding whether the options are the same.
	; fragile:   also report "Fragile" pairs (see above).  Callers decide which of them
	;            matter; e.g. a longer item already in the no-sort section is safe.
	; For speed in a whole-library scan, callers may skip pairs where neither
	; trigger contains the other (InStr, case-insensitive) -- those never conflict.
	static Compare(o, i, ignoreFx := false, fragile := false) {
		cs := o.cs && i.cs   ; case-sensitive only when BOTH have C
		sameTrig := this.TrigEq(o.trig, i.trig, cs)

		; Exact duplicates
		if sameTrig && ((ignoreFx ? o.canonFx : o.canon) = (ignoreFx ? i.canonFx : i.canon))
			return {kind: "Dup", msg: this.Loc(i) " has the same trigger and options as " this.Loc(o) ".", a: o, b: i, why: "", partial: ""}

		; Same trigger, one word-beginning only (*) and the other word-ending only (?).
		; They fix different parts of words (e.g. :*:teh::the and :?:teh::the), so both are kept.
		; (A *? item is NOT tolerated here: it also covers word starts and word ends.)
		if sameTrig && ((this.StarOnly(i) && this.QOnly(o)) || (this.QOnly(i) && this.StarOnly(o)))
			return 0

		; One trigger inside the other -- which one fires first, and is the longer one needed?
		if (StrLen(o.trig) <= StrLen(i.trig)) && InStr(i.trig, o.trig, cs)
			r := this.AnalyzePair(o, i, cs, fragile)
		else if InStr(o.trig, i.trig, cs)
			r := this.AnalyzePair(i, o, cs, fragile)
		else
			return 0
		if !IsObject(r) && sameTrig
			r := this.AnalyzePair(i, o, cs, fragile)
		return r
	}

	; Checks whether item A (whose trigger is found inside B's trigger) stops item B from working.
	; It works out which item fires first while B's trigger is being typed.  If A fires first
	; (or wins the tie), B never fires.  B is also redundant when letting A fire gives the same
	; final text:  B's replacement = (B's text before A) A's replacement (B's text after A).
	static AnalyzePair(A, B, cs, fragile := false) {
		lenA := StrLen(A.trig), lenB := StrLen(B.trig)
		if (lenA > lenB)
			return 0
		sameTrig := (lenA = lenB)
		if sameTrig && A.blocker
			return 0                             ; a blocker for its own word is intentional

		best := 0, bestPos := 0, startAt := 1
		while (pos := InStr(B.trig, A.trig, cs, startAt)) {
			startAt := pos + 1
			if !A.q && (pos > 1) && !this.IsEndChar(SubStr(B.trig, pos - 1, 1))
				continue                         ; A needs a word start here
			endPos := pos + lenA - 1
			if A.star
				fireAt := endPos
			else if (endPos = lenB)
				fireAt := lenB + 1               ; the end char typed after B's trigger
			else if this.IsEndChar(SubStr(B.trig, endPos + 1, 1))
				fireAt := endPos + 1
			else
				continue                         ; A would wait for an end char that never comes
			if !best || (fireAt < best)
				best := fireAt, bestPos := pos
		}
		if !best
			return 0
		fireB := B.star ? lenB : lenB + 1
		if (best > fireB)
			return 0                             ; B fires first, so A never gets in its way
		sameKey := (best = fireB)
		if sameKey && sameTrig && (A.ord > B.ord)
			return 0                             ; the reverse comparison reports this pair

		; Partial overlap: B still works in some situations where A doesn't match
		midWord := !A.q && B.q
		caseOnly := A.cs && !B.cs
		partial := midWord ? "mid" : (caseOnly ? "case" : "")
		note := (partial != "") ? " (Only partly: " this.Loc(B) " still works " (midWord ? "in the middle of words" : "for other capitalizations") ".)" : ""

		; Without a Z reset, A firing early doesn't stop B from completing later
		if !sameKey && !A.reset {
			if A.blocker
				return 0                         ; the blocker changed nothing, so B still works
			return {kind: "Dead", why: "noZ", partial: partial, a: A, b: B
				, msg: this.Loc(A) " fires partway through " this.Loc(B) ", and since it has no Z reset, " this.Loc(B) " then fires on the changed text." note}
		}

		prefixB := SubStr(B.trig, 1, bestPos - 1)
		suffixB := SubStr(B.trig, bestPos + lenA)
		if (partial = "") && A.hasRepl && B.hasRepl && (B.repl == prefixB A.repl suffixB)
			return {kind: "Redundant", why: "", partial: "", a: A, b: B
				, msg: this.Loc(B) " is redundant. " this.Loc(A) " already gives the same result, so " this.Loc(B) " can be deleted."}
		if sameKey && (A.ord > B.ord) {
			if !fragile
				return 0                         ; longer item loads first, so both work
			return {kind: "Fragile", why: "", partial: partial, a: A, b: B
				, msg: this.Loc(B) " only works while it stays above " this.Loc(A) ".  If a sort puts " this.Loc(A) " first, " this.Loc(B) " is blocked.  Moving " this.Loc(B) " into the no-sort section makes the pair safe." note}
		}
		if sameKey && !sameTrig {
			fix := (A.lib != B.lib) ? " (" A.lib " loads before " B.lib ", so this needs a manual fix.)" : " Move " this.Loc(B) " above it (into the no-sort section)."
			return {kind: "Order", why: "", partial: partial, a: A, b: B
				, msg: this.Loc(B) " is blocked because " this.Loc(A) " is above it." fix note}
		}
		if sameTrig
			return {kind: "Dead", why: "same", partial: partial, a: A, b: B
				, msg: this.Loc(B) " can never fire. " this.Loc(A) " has the same trigger and fires first." note}
		return {kind: "Dead", why: "first", partial: partial, a: A, b: B
			, msg: this.Loc(B) " can never fire. " this.Loc(A) " fires first while it is being typed." note}
	}
}
