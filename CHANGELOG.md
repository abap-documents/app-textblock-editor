# Changes

## 0.6.1

English only. The tools menu has no language button and no German texts. Its HTML link opens the email frame of the Text Block Editor.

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
