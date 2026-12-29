# Changes

## 0.6.2

A text file in the code page of Windows is read. A file with an umlaut or a euro sign from an older editor was refused with "INVALID_UTF8". A UTF-16 file or a file that is no text is refused with the advice to save it as UTF-8.

A file that is empty or has more than 50000 characters no longer replaces the current text.

Save version says which version it saved. Until now only the new row in the table at the end of the page showed it.

The email frame follows the Ocean theme at once, as it does with every other change of the text. The logo, the caption and the link of the button have a label; they only had a placeholder, which is gone as soon as the field is filled.

An address the button of an email frame cannot use is reported. Only an address that starts with https:// becomes a link; with any other one the message showed the caption as plain text and the status line said nothing.

A screen reader names every field by its label, and a click on a label goes to its field. The labels stood above the fields without a connection.

Built with abap-textblocks 0.4.1 and abap-pdf 0.11.1.

The button of the email frame is a table cell with the color of the brand, so Outlook shows it as a button too.

## 0.6.1

Values with Windows line ends are read as the template already was: the carriage return no longer ends up in the value, and a blank line between two values is skipped instead of being refused.

Saving a text of more than 50000 characters names the length as the reason, and the limit of 50 versions has its own message. Appending a version to an empty text no longer puts an empty paragraph in front. The status line leaves out `Fields` for a text without placeholders and says `1 paragraph`.

The preview of an email frame shows the frame: the title in the color of the theme, the logo's place and the button. It was shown as plain text without them. The message stands in an isolated frame, where no script runs and no link opens.

The picture in the README shows the current editor.

abaplint 2.120.154 with every rule that fits the code. The README lists the ones that are off and why.

English only. The tools menu has no language button and no German texts. Its HTML link opens the email frame of the Text Block Editor.

An uploaded text file that starts with a byte order mark - as Notepad and Excel save UTF-8 - is read without it. The mark stayed in front of the first line, so its `# ` was not taken as a heading: the line came out as a paragraph that began with an invisible character and the number sign.

The tools package is taken at the commit where the menu also opens with the Option key of a Mac (Option+M, Z and Y arrive there as µ, Ω and ¥), where `adoc-app-deps` stops when `package.json` and `web/package.json` name it at different commits, and where the unit tests no longer run the copy of `src` a page build left in `.deps`.

Built with abap-pdf 0.11.0, abap-docx 0.6.1, abap-html 0.3.0 and abap-textblocks 0.4.0.

## 0.6.0

Include the HTML Editor: the box **Email frame** puts the block into the frame `z2ui5_cl_html_editor` of app-html-editor 0.5.0 produced - heading, optional logo, optional button, wine or ocean theme - and `?frame=1` opens the editor that way. With the frame off the editor is unchanged. abap-html is a new dependency. Migration: install abap-html, remove the package of app-html-editor before pulling this release, and open `?app_start=z2ui5_cl_text_editor&frame=1` where `?app_start=z2ui5_cl_html_editor` was used.

## 0.5.0

Add an explicit return option for the most recently rendered text.html in a Studio session. Use Preview first. The ordinary snapshot stays available without the file.

## 0.4.0

Add a bilingual tools menu, navigation between editors and local text undo and redo.

## 0.3.1

Mount the Studio return button after UI5 document replacement. Check the button after a project transfer in Chromium.

## 0.3.0

Return processed editor fields to the originating Studio project.

## 0.2.0

Accept temporary project data from Document Studio in the same browser tab.
