# Text Block Editor

[Open the browser demo](https://abap-documents.github.io/app-textblock-editor/) · No SAP login required. Reload to reset the example.

Write multilingual templates with paragraph styles and &NAME& placeholders.
**Preview** updates formatted text, HTML and plain text. Save a version in
the current session, then restore or insert its template by number. Values
stay separate from version history. Save a reusable UTF-8 template as TXT
and open it again later. Export the rendered result as HTML source, DOCX or PDF.
The PDF uses the library's built-in Helvetica character set. This editor
does not overwrite SAP standard texts.

**HTML source** downloads `message.html.txt` as plain text. abap2UI5 blocks direct HTML downloads.

## Email frame

Tick **Email frame** to put the block into the frame of an HTML message, as the HTML Editor
(app-html-editor) did: a heading with the title above the text, an optional logo by content ID,
an optional button with its caption and HTTPS destination below it, in the wine or the ocean theme
of [abap-html](https://github.com/abap-documents/abap-html). The preview and the HTML source then
carry the frame; the plain text, the PDF and the Word file stay the block itself. With the frame on,
the preview follows every change of the text and the values.

`?frame=1` opens the editor with the frame on and the example of the HTML Editor:
<https://abap-documents.github.io/app-textblock-editor/?frame=1>. On your system that is
`?app_start=z2ui5_cl_text_editor&frame=1`. Without the frame the editor is what it was.

![Example screen](docs/example.png)

## Run in SAP

Install the following dependencies with abapGit, then this repository in its
own package. The links point to the revisions used for verification.

- [abap2UI5](https://github.com/abap2UI5/abap2UI5/tree/24a7703b76542c03cdf1b88826843f39f2b34adf)
- [ui-toolkit](https://github.com/abap2UI5-addons/ui-toolkit/tree/c5ce28796af47fb71d4bfbec6ece95b40ee49ef9)
- [abap-pdf](https://github.com/abap-documents/abap-pdf/tree/102bad8a63d760636ab20a647b05bebbac5d7a75)
- [abap-docx](https://github.com/abap-documents/abap-docx/tree/9fb00611c905b375657fa29e17ec20f6143bb24e)
- [abap-html](https://github.com/abap-documents/abap-html/tree/8dd095445caf5674d90ae69b34711754a64bf838)
- [abap-textblocks](https://github.com/abap-documents/abap-textblocks/tree/c70535939f23c1bd128e09764b5142746ce2b8fe)

Open `?app_start=z2ui5_cl_text_editor` on your abap2UI5 endpoint.
Choose **Example** to replace the current work with the sample. Edits live
in the current app session. Download your work before leaving. Uploaded files
are processed on your ABAP system. Use trusted inputs only.

## Development

Run `npm ci` and `npm test` with Node.js 22 and Git. The scripts fetch
the revisions in [.github/upstream.json](.github/upstream.json) under
`.deps`, check Standard ABAP 7.50 syntax and UI5 controls, and run the
app's ABAP Unit tests on the transpiled framework. Run `npm run test:unit`
to repeat just the ABAP tests.

[abaplint.jsonc](abaplint.jsonc) lists every rule of abaplint. The compatibility check
reads it as plain JSON and applies it to the 7.02 source as well, so the reasons for
the rules that are off or limited stand here:

- `object_naming`, `class_attribute_names`, `method_parameter_names`, `local_variable_names`: they ask for prefixes, `no_prefixes` forbids them. The names here are mixed, and the public ones cannot change.
- `no_public_attributes`: abap2UI5 binds the public attributes of an app to the view.
- `line_break_multiple_parameters`, `keep_single_parameter_on_one_line`: they contradict the layout of the view builder chains, one call per line.
- `no_inline_in_optional_branches`: contradicts `prefer_inline`, it reports even `LOOP AT ... INTO DATA(...)`.
- `prefer_raise_exception_new`: `RAISE EXCEPTION NEW` needs ABAP 7.52.
- `types_naming` also accepts the `temp1_...` types the downport to 7.02 generates.
- The files `zabapdoc_cl_adoc_tb_*` are copies from the `optional` folder of abap-textblocks. Four rules skip them until they change there.

## Browser demo

The browser bootstrap and webpack configuration were first written for the
[PDF editor](https://github.com/abap-documents/app-pdf-form-editor) (MIT, see web/LICENSE).
The ABAP runs in the tab using an in-memory database. OpenUI5 loads from
its CDN. Use sample data and download any results before refreshing.

With Node.js 22 and Git installed, run the following from the repository root.

```sh
cd web
npm ci
npm run build
npx playwright install chromium
npm test
npm run serve
```

The build scripts, the webpack configuration and the browser entry of the page come from [`@abap-documents/tools`](https://github.com/abap-documents/.github/tree/main/tools/app), which both `package.json` files name by commit.

## Document tools

[Studio](https://abap-documents.github.io/app-document-studio/) · [Guides](https://abap-documents.github.io/docs/) · [Templates](https://github.com/abap-documents/templates)

The shared workflows check Standard ABAP 7.50 syntax, transpiled unit tests and Chromium. SAP runtime compatibility and physical output remain unverified.

This app includes the optional PDF and Word adapter classes. Install only the core of abap-textblocks. Use Studio for a local history with an optional translation and exchange templates with Open TXT.

### ABAP versions

The compatibility workflow checks Cloud syntax and rewrites a copy for Standard ABAP 7.02. Run `npm ci && npm run prepare:deps && npx adoc-app-compat` locally. Use the generated `702` branch with the corresponding [dependency revisions](.github/702.json) on older systems. Syntax checks do not verify SAP activation, UI5 runtime or platform-specific APIs.

Open this editor from a [Studio project](https://abap-documents.github.io/app-document-studio/projects.html) on the same origin. The editor consumes the transfer once in the same tab. Use synthetic data only. Return to Studio to change the source project.

## Return to Studio

The editor returns its processed fields to the Studio project it was opened from.

Use Preview or another editor action before choosing Return snapshot to Studio. The browser sends the latest processed field values back to the same tab, not an uploaded file. Save a project revision there. The standalone editor never creates a return transfer.

## Tools menu

The menu of the browser demo leads to the other editors and offers undo and redo of text input.

Use Alt+M to open the menu. Alt+Z and Alt+Y step through the last 50 text input events on still-mounted fields. Re-rendered controls, files and server actions are outside that history. Process the edited data with Preview before returning to Studio. Menu links open separate tabs.
