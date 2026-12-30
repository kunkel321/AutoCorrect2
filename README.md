# AutoCorrect for v2 Package.
This started as a version of the 2007 AutoHotkey script, AutoCorrect.ahk, though it has evolved into a package of several interrelated scripts.  It is written in AHK v2 code, and so is called "AutoCorrect2."  Please note that the .exe files are not compiled versions of the same-named .ahk files.  Rather, they are a copies of AutoHotKey.exe that were downloaded from the AutoHotkey site, and renamed, to match the .ahk file.  Keeping the two in the same folder allows the user to run the code "portably," right from the folder.   

Thread on AHK Forum: https://www.autohotkey.com/boards/viewtopic.php?f=83&t=120220

_Stephen Kunkel (kunkel321)_

# Start Here.
- Run: AutoCorrect2\Core\AutoCorrect2.exe
- Then press _Win+H_

# Youtube Screencasts
The production quality is not great. :- / 

- intro-initial setup (~25 min) 12-27-2026 https://youtu.be/qrssOox-3pU
- SettingsDashboard and common settings (~23 min) 12-29-2026 https://youtu.be/G-J8HjSx1KM

Older videos:  As I remake them, the newer versions will be above this line-----
There have been many changes in AC2 and the related tools in 2026, so some of the info in the older screencasts is outdated.

-HotstringHelper demo -- Boilerplates 2-16-2026 https://www.youtube.com/watch?v=lN3VxNKxgVk

-HotstringHelper demo -- AutoCorrects 2-22-2026 (42 min.) https://www.youtube.com/watch?v=rrlKCJvl-A4

-f() function overview 2-28-2026 https://www.youtube.com/watch?v=BLhpojuIl-k

-AutoCorrect Log usage/analysis 3-1-2026 (33 min.) https://www.youtube.com/watch?v=k88hTDbr_U4

-Manual Correction Logger 3-7-2026 https://www.youtube.com/watch?v=PgpJhr5T46k

# Setup/Update Recommendation
- I don't really do compiled installable "releases," so, for the first-time setup, download the entire AutoCorrect-main.zip from the above [<> Code] drop button.
- For subsequent updates, use the Updater.exe tool in the Tools folder.
- Be sure to check out the Tools\SettingsDashboard.exe tool.

# Contributors
It's worth noting that only one other person -- Robert -- has contributed code _via the GitHub push mechanism_, but many others have made **significant** contributions by other means (usually the AutoHotkey forums).  In November 2026 several valuable improvements came from collaboration with @VitaKaninen.  I'll list the rest of them here eventually, but they can also be found in the code comments of the various ahk files in the repository. 

# Hotstring Helper 2 – Quick Sheet
![Screenshot of hotstringhelper main gui](https://github.com/kunkel321/AutoCorrect2/blob/main/Resources/Images/GUI%20quicksheet.png)
1.	The Options Box.  Hotstring options go here.
2.	The Hotstring (Trigger string) Box.  Upon pressing the hotkey, this box gets populated with the word on the clipboard.  If many words are on the clipboard, an acronym is generated.  If the Exam Pane is open, adding a letter to the beginning or end of the trigger will cause the same letter to be automatically added to the replacement text.  Shift+Left focuses the Trigger Box.  Ctrl-Up/Down or Ctrl-Mouse Wheel toggles font size.
3.	If the string in the Trigger Box corresponds to any English words, it will turn red and warn you.  
4.	On-board help system.  Also press F1 while any form element is selected.
5.	The Make Bigger toggle button makes the Replacement Box much larger.
6.	The Show Symbols toggle button makes the Replacement Box read only and shows characters for new  lines, tabs, and spaces.
7.	Unwrap multi-line boilerplate text into one line, with “`n” characters.
8.	The Replacement Box.  For autocorrects, this will likely be a single word.   For boilerplate templates, it might be a whole paragraph. 
9.	The Make Function checkbox instructs HH to create the hotstring with the f() function syntax, such as :B0X*:automasion::f("automation") 
10.	The Log checkbox uses a second parameter in the f() function if the item is restricted from logging. (Useful for short boilerplate items.)
11.	The Paste checkbox uses a third parameter in the f() to evoke pasting the replacement, rather than typing it. (Useful for long boilerplate items, such as paragraphs.)
12.	Selector for appending string to AutoCorrect (AC) or Boilerplate (BP) library.  (If neither selected, default is AC.)
13.	The Comments Box.  Text entered here is added to the new hotstring as an inline comment. 
14.	The Append Button combines the content of the boxes into a hotstring and (after doing a validity check) appends it to the Hotstring Library, then restarts the AutoCorrect script.  Pressing Enter does this too, but only if the replacement box is not active.  The Append Button has no effect when in Show Symbols mode.  
Shift-Click sends the hotstring to the clipboard, rather than appending it.  
Ctrl-Click appends the hotstring, but does not restart the script.  
Alt-Click sends the hotstring to the Suggester Tool for analysis.
15.	The Check Button does a validity check but does not append the item.  Mostly this consists of ensuring that the new hotstring doesn’t conflict with any existing ones. 
16.	The Exam Button opens the Exam Pane (as seen in the image).  When the Pane is open, the button shows “Done.”   Right-Click, or Shift-Click will open a Control Panel (not shown), which has several links to other tools. 
17.	The Spell Button sends the content of the Replacement Box to LanguageTool.org’s API (free) and returns spelling and/or grammar suggestions.  
18.	If a word from the Replacement, Misspells, or Fixes box is selected, the Look Button will search the on-board WordNet dictionary for a definition.  Right-click uses the online GCIDE dictionary.  If no definition is found, optionally look up the word in ChatGPT (not free).
19.	Cancel hides the HH form and puts the previous content of the clipboard back.  Esc does the same thing. 
(Note that the following items are part of the Exam Pane and are only for refining autocorrect entries.  They are not useful for boilerplate template hotstrings.)
20.	The tall Left-Trim Button simultaneously trims a single letter from the  beginning of the trigger string and the replacement string.
21.	The Delta String shows which parts of the autocorrect entry get changed, and which parts can safely be trimmed.  As letters are trimmed, the trimmed letter turn red.  Click to reset.
22.	The tall Right-Trim Button trims a letter from the ends.
23.	The Radio Buttons set the hotstring as a word-beginning, word-ending, or word-middle item.  The Options Box is automatically updated to match.  Right-Click any item to unselect all of them.
24.	The wide Undo button will undo the trims.  Ctrl-z also does.  Shift-Click or Shift-Ctrl-z will undo all trims, resetting the originally-captured trigger and replacement.  
25.	Web Frequencies are the sum of the number of times the words in the Misspells or Fixes lists occur on the internet.  This helps to see if the words are common English words or if they are obscure.  The Fixes [] and Misspells [] just shows the number of items in each list.
26.	The Misspells Box lists all of the English words that correspond to the text string in the Trigger Box and hence would be misspelled from the use of the autocorrection item as it is.  
27.	The Fixes Box is a list of the words that can potentially be fixed by the current autocorrect item.   Trimming, or changing the radios, will change the number of Misspells and Fixes.   

Please see the User Manual for more information. https://github.com/kunkel321/AutoCorrect2/tree/main/Documentation

# Icon on main AutoCorrect2 parent folder:
- The files in the sub folders all use relative folder paths, so you should be able to unzip the AutoCorrect2.zip and put the folder anywhere.  Note however that the desktop.ini in each folder that Windows uses for the custom icon location has to be an absolute path.  Mine is "C:\Users\steve\OneDrive\Documents\GitHub\AutoCorrect2\Resources\Icons\AhkBluePsicon.ico".  You should change that to the path on your own computer.  Similarly, optional icons for the subfolders ("folder-core.ico", "folder-data.ico", etc) are in the Resources\ folder, but they also must be assigned by the end user. 
