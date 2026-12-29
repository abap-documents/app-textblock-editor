CLASS z2ui5_cl_text_editor DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES z2ui5_if_app.
    DATA mv_status TYPE string.
    DATA mv_type TYPE string.
    TYPES: BEGIN OF ty_revision,
             id       TYPE string,
             name     TYPE string,
             language TYPE string,
             source   TYPE string,
           END OF ty_revision.
    DATA mv_name TYPE string.
    DATA mv_language TYPE string.
    DATA mv_source TYPE string.
    DATA mv_values TYPE string.
    DATA mv_html TYPE string.
    DATA mv_plain TYPE string.
    DATA mv_preview TYPE string.
    DATA mv_revision TYPE string.
    DATA mt_versions TYPE STANDARD TABLE OF ty_revision WITH EMPTY KEY.
    DATA mv_upload TYPE string.
    DATA mv_filename TYPE string.
    DATA mv_frame TYPE abap_bool.
    DATA mv_ocean TYPE abap_bool.
    DATA mv_link TYPE string.
    DATA mv_action TYPE string.
    DATA mv_logo TYPE string.

  PROTECTED SECTION.
    DATA client TYPE REF TO z2ui5_if_client.
    DATA history TYPE STANDARD TABLE OF ty_revision WITH EMPTY KEY.
    METHODS example.
    METHODS refresh.
    METHODS view_display.
    METHODS download
      IMPORTING
        content  TYPE xstring
        mime     TYPE string
        filename TYPE string.
    METHODS check_input.
    METHODS build RETURNING VALUE(result) TYPE REF TO zabapdoc_cl_adoc_textblocks.
    METHODS framed IMPORTING body TYPE string RETURNING VALUE(result) TYPE string.
    METHODS preview IMPORTING html TYPE string RETURNING VALUE(result) TYPE string.
    METHODS save.
    METHODS restore IMPORTING append_mode TYPE abap_bool DEFAULT abap_false.
    METHODS open_text.
    METHODS uploaded_text RETURNING VALUE(result) TYPE string.
    METHODS windows_text IMPORTING content TYPE xstring RETURNING VALUE(result) TYPE string.
ENDCLASS.

CLASS z2ui5_cl_text_editor IMPLEMENTATION.
  METHOD z2ui5_if_app~main.
    me->client = client.
    DATA(event) = client->get_event( ).
    TRY.
        IF client->check_on_init( ).
          " ?frame=1 opens the editor with the email frame, as the HTML editor did.
          mv_frame = xsdbool( client->get_start_param( `frame` ) = `1` ).
          example( ).
        ELSEIF event = `EXAMPLE`.
          example( ).
        ENDIF.
        IF event = `FRAME` AND mv_frame = abap_true AND mv_action IS INITIAL.
          mv_action = `Open order`.
        ENDIF.
        IF event = `UPLOAD`.
          IF strlen( mv_upload ) > 14000000.
            RAISE EXCEPTION TYPE z2ui5_cx_utk_util_error EXPORTING val = `Choose a file smaller than 10 MB.`.
          ENDIF.
          open_text( ).
        ENDIF.
        CASE event.
          WHEN `SAVE`.
            save( ).
          WHEN `RESTORE`.
            restore( ).
          WHEN `INSERT`.
            restore( abap_true ).
          WHEN `TXT`.
            download( content = z2ui5_cl_utk_util_context=>conv_get_xstring_by_string( mv_source )
                      mime = `text/plain` filename = `template.txt` ).
        ENDCASE.
        mv_type = `Success`.
        " Downloads always use the current input, even without a prior preview.
        refresh( ).
        IF event = `SAVE`.
          mv_status = |Saved as version { mv_revision }. { mv_status }|.
        ENDIF.
        CASE event.
          WHEN `HTML`.
            download( content = z2ui5_cl_utk_util_context=>conv_get_xstring_by_string( mv_html )
                      mime = `text/plain` filename = `message.html.txt` ).
          WHEN `PDF`.
            download( content = zabapdoc_cl_adoc_tb_pdf=>render( build( ) )
                      mime = `application/pdf` filename = `message.pdf` ).
          WHEN `DOCX`.
            download( content = zabapdoc_cl_adoc_tb_docx=>render( build( ) )
                      mime = `application/vnd.openxmlformats-officedocument.wordprocessingml.document` filename = `message.docx` ).
        ENDCASE.
      CATCH cx_root INTO DATA(error).
        mv_type = `Error`.
        mv_status = error->get_text( ).
        CLEAR: mv_plain, mv_html, mv_preview.
    ENDTRY.
    CLEAR: mv_upload, mv_filename.
    view_display( ).
  ENDMETHOD.

  METHOD example.
    IF mv_frame = abap_true.
      CLEAR: mv_ocean, mv_link, mv_logo.
      mv_action = `Open order`.
      mv_name = `Dispatch notice`.
    ELSE.
      mv_name = `ORDER_CONFIRMATION`.
    ENDIF.
    mv_language = `EN`.
    mv_source = |# Order &ORDER&\nDear &CUSTOMER&,\nYour order is ready for collection.\n- Bring your order number.\n- Meet us at &LOCATION&.|.
    mv_values = |ORDER=4711\nCUSTOMER=Alex Miller\nLOCATION=Dock 4|.
    CLEAR mv_revision.
  ENDMETHOD.

  METHOD refresh.
    DATA(text) = build( ).
    mv_html = text->to_html( ).
    IF mv_frame = abap_true.
      mv_html = framed( mv_html ).
      mv_preview = preview( mv_html ).
    ENDIF.
    mv_plain = text->to_text( ).
    DATA(count) = lines( text->template( ) ).
    DATA(unit) = COND string( WHEN count = 1 THEN `paragraph` ELSE `paragraphs` ).
    mv_status = |{ mv_name } / { mv_language } / { count } { unit }|.
    DATA(fields) = concat_lines_of( table = text->placeholders( ) sep = `, ` ).
    IF fields IS NOT INITIAL.
      mv_status = |{ mv_status } / Fields { fields }|.
    ENDIF.
    IF mv_frame = abap_true AND mv_link IS NOT INITIAL AND mv_link NP `https://+*`.
      " the frame shows the caption of such a button as plain text
      mv_type = `Warning`.
      mv_status = |The button has no link. Enter an address that starts with https://. { mv_status }|.
    ENDIF.
    mt_versions = history.
  ENDMETHOD.

  METHOD framed.
    DATA(theme) = COND string( WHEN mv_ocean = abap_true THEN `ocean` ELSE `wine` ).
    DATA(header) = zabapdoc_cl_adoc_html=>create( theme ).
    header->image( alt = `Logo` cid = mv_logo )->heading( mv_name ).
    DATA(footer) = zabapdoc_cl_adoc_html=>create( theme ).
    IF mv_link IS NOT INITIAL.
      footer->button( text = mv_action href = mv_link ).
    ENDIF.
    result = header->render( ) && body && footer->render( ).
  ENDMETHOD.

  METHOD preview.
    " The message as a mail client shows it. The sandbox lets no script run and no link open.
    result = |<iframe title="Email preview" sandbox="" style="width:100%;height:24rem;border:0;background:white" srcdoc="| &&
             |{ escape( val = html format = cl_abap_format=>e_html_attr ) }"></iframe>|.
  ENDMETHOD.

  METHOD open_text.
    DATA(text) = uploaded_text( ).
    IF text IS INITIAL OR strlen( text ) > 50000.
      " the current text stays
      RAISE EXCEPTION TYPE z2ui5_cx_utk_util_error EXPORTING val = `Open a text file with 1 to 50000 characters. The current text is unchanged.`.
    ENDIF.
    mv_source = text.
  ENDMETHOD.

  METHOD uploaded_text.
    DATA(content) = z2ui5_cl_utk_util_context=>conv_get_xstring_by_data_uri( mv_upload ).
    " Notepad and Excel save UTF-8 with a byte order mark in front. It is not part of the text.
    DATA(mark) = CONV xstring( 'EFBBBF' ).
    IF xstrlen( content ) >= 3 AND content(3) = mark.
      content = content+3.
    ENDIF.
    TRY.
        result = z2ui5_cl_utk_util_context=>conv_get_string_by_xstring( content ).
      CATCH z2ui5_cx_utk_util_error.
        result = windows_text( content ).
    ENDTRY.
  ENDMETHOD.

  METHOD windows_text.
    " Bytes that are no UTF-8: the text of an older editor is saved in the code page of Windows. The first 128
    " characters are the same there; A0 to FF have the code points of Unicode, 80 to 9F their own.
    CONSTANTS first TYPE string VALUE `E282AC C281 E2809A C692 E2809E E280A6 E280A0 E280A1 CB86 E280B0 C5A0 E280B9 C592 C28D C5BD C28F`.
    CONSTANTS second TYPE string VALUE `C290 E28098 E28099 E2809C E2809D E280A2 E28093 E28094 CB9C E284A2 C5A1 E280BA C593 C29D C5BE C5B8`.
    DATA utf8 TYPE string.
    DATA offset TYPE i.
    IF xstrlen( content ) > 200000.
      RAISE EXCEPTION TYPE z2ui5_cx_utk_util_error EXPORTING val = `This is no text. Save the file as UTF-8 text and open it again.`.
    ENDIF.
    DATA(hex) = CONV string( content ).
    DATA(size) = strlen( hex ).
    DATA(high) = ``.
    DATA(low) = ``.
    WHILE offset < size.
      high = substring( val = hex off = offset len = 1 ).
      low = substring( val = hex off = offset + 1 len = 1 ).
      offset = offset + 2.
      CASE high.
        WHEN `8` OR `9`.
          utf8 = utf8 && segment( val   = COND #( WHEN high = `8` THEN first ELSE second )
                                  index = find( val = `0123456789ABCDEF` sub = low ) + 1
                                  sep   = ` ` ).
        WHEN `A` OR `B`.
          utf8 = |{ utf8 }C2{ high }{ low }|.
        WHEN `C` OR `D` OR `E` OR `F`.
          utf8 = |{ utf8 }C3{ translate( val = high from = `CDEF` to = `89AB` ) }{ low }|.
        WHEN OTHERS.
          IF high = `0` AND low = `0`.
            " a zero byte is in no such text: UTF-16, or a file that is no text at all
            RAISE EXCEPTION TYPE z2ui5_cx_utk_util_error EXPORTING val = `This is no text. Save the file as UTF-8 text and open it again.`.
          ENDIF.
          utf8 = |{ utf8 }{ high }{ low }|.
      ENDCASE.
    ENDWHILE.
    result = z2ui5_cl_utk_util_context=>conv_get_string_by_xstring( CONV #( utf8 ) ).
  ENDMETHOD.

  METHOD download.
    DATA(uri) = |data:{ mime };base64,{ z2ui5_cl_utk_util_context=>conv_encode_x_base64( content ) }|.
    client->follow_up_action( val   = z2ui5_if_client=>cs_event-download_b64_file
                              t_arg = VALUE string_table( ( uri ) ( filename ) ) ).
  ENDMETHOD.

  METHOD check_input.
    IF mv_source IS INITIAL OR mv_name IS INITIAL OR mv_language IS INITIAL OR strlen( mv_source ) > 50000.
      RAISE EXCEPTION TYPE z2ui5_cx_utk_util_error EXPORTING val = `Enter a name, language and 1 to 50000 characters of text.`.
    ENDIF.
  ENDMETHOD.

  METHOD build.
    DATA rows TYPE string_table.
    check_input( ).
    result = zabapdoc_cl_adoc_textblocks=>create( ).
    SPLIT mv_source AT |\n| INTO TABLE rows.
    LOOP AT rows INTO DATA(row).
      row = replace( val = row sub = |\r| with = `` occ = 0 ).
      DATA(style) = `P`.
      IF strlen( row ) >= 2.
        CASE row(2).
          WHEN `# `.
            style = `H1`.
          WHEN `- `.
            style = `LI`.
          WHEN `* `.
            style = `B`.
          WHEN `/ `.
            style = `I`.
          WHEN `_ `.
            style = `U`.
        ENDCASE.
        IF style <> `P`.
          row = substring( val = row off = 2 ).
        ENDIF.
      ENDIF.
      result->add( text = row style = style ).
    ENDLOOP.
    SPLIT mv_values AT |\n| INTO TABLE rows.
    LOOP AT rows INTO DATA(pair).
      pair = replace( val = pair sub = |\r| with = `` occ = 0 ).
      IF pair CO ` `.
        CONTINUE.
      ENDIF.
      DATA(pos) = find( val = pair sub = `=` ).
      IF pos < 1.
        RAISE EXCEPTION TYPE z2ui5_cx_utk_util_error EXPORTING val = `Enter one NAME=value per line.`.
      ENDIF.
      result->set( name  = condense( substring( val = pair len = pos ) )
                   value = substring( val = pair off = pos + 1 ) ).
    ENDLOOP.
  ENDMETHOD.

  METHOD save.
    check_input( ).
    IF lines( history ) >= 50.
      RAISE EXCEPTION TYPE z2ui5_cx_utk_util_error EXPORTING val = `This session already holds 50 versions. That is the limit.`.
    ENDIF.
    mv_revision = |{ lines( history ) + 1 }|.
    INSERT VALUE #( id = mv_revision name = mv_name language = mv_language source = mv_source ) INTO TABLE history.
    mt_versions = history.
  ENDMETHOD.

  METHOD restore.
    READ TABLE history INTO DATA(entry) WITH KEY id = mv_revision.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE z2ui5_cx_utk_util_error EXPORTING val = `Enter an existing version number.`.
    ENDIF.
    IF append_mode = abap_true AND mv_source IS INITIAL.
      mv_source = entry-source.
    ELSEIF append_mode = abap_true.
      mv_source = mv_source && |\n| && entry-source.
    ELSE.
      mv_name = entry-name.
      mv_language = entry-language.
      mv_source = entry-source.
    ENDIF.
  ENDMETHOD.

  METHOD view_display.
    DATA(view) = z2ui5_cl_ui5_view_builder=>factory( )->ele( n = `View` ns = `mvc`
        )->a( n = `xmlns` v = `sap.m`
        )->a( n = `xmlns:mvc` v = `sap.ui.core.mvc`
        )->a( n = `xmlns:core` v = `sap.ui.core`
        )->a( n = `xmlns:l` v = `sap.ui.layout`
        )->a( n = `xmlns:z2ui5` v = `z2ui5.cc`
        )->a( n = `displayBlock` v = `true`
        )->a( n = `height` v = `100%` ).
    DATA(page) = view->ele( `Page`
        )->a( n = `title` v = `Text Block Editor`
        )->a( n = `showNavButton` b = client->check_app_prev_stack( )
        )->a( n = `navButtonPress` v = client->_event_nav_app_leave( ) ).
    DATA(node) = page->ele( `subHeader` ).
    DATA(bar) = node->ele( `OverflowToolbar` ).
    bar->tag( `Button`
        )->a( n = `text` v = `Example`
        )->a( n = `press` v = client->_event( `EXAMPLE` )
        )->a( n = `icon` v = `sap-icon://education` ).
    bar->tag( n = `FileUploader` ns = `z2ui5`
        )->a( n = `value` v = client->_bind( mv_upload )
        )->a( n = `path` v = client->_bind( mv_filename )
        )->a( n = `buttonText` v = `Open TXT`
        )->a( n = `buttonOnly` v = `true`
        )->a( n = `fileType` v = `txt`
        )->a( n = `checkDirectUpload` v = `true`
        )->a( n = `upload` v = client->_event( `UPLOAD` ) ).
    bar->tag( `Button`
        )->a( n = `text` v = `Save version`
        )->a( n = `press` v = client->_event( `SAVE` )
        )->a( n = `icon` v = `sap-icon://save` ).
    bar->tag( `Button`
        )->a( n = `text` v = `TXT`
        )->a( n = `press` v = client->_event( `TXT` )
        )->a( n = `icon` v = `sap-icon://download` ).
    bar->tag( `Button`
        )->a( n = `text` v = `HTML source`
        )->a( n = `press` v = client->_event( `HTML` )
        )->a( n = `icon` v = `sap-icon://download` ).
    bar->tag( `Button`
        )->a( n = `text` v = `PDF`
        )->a( n = `press` v = client->_event( `PDF` )
        )->a( n = `icon` v = `sap-icon://download` ).
    bar->tag( `Button`
        )->a( n = `text` v = `DOCX`
        )->a( n = `press` v = client->_event( `DOCX` )
        )->a( n = `icon` v = `sap-icon://download` ).
    bar->tag( `ToolbarSpacer` ).
    bar->tag( `Button`
        )->a( n = `text` v = `Preview`
        )->a( n = `press` v = client->_event( `RUN` )
        )->a( n = `icon` v = `sap-icon://refresh`
        )->a( n = `type` v = `Emphasized` ).
    bar->tag( `Link` )->a( n = `text` v = `Studio` )->a( n = `href` v = `https://abap-documents.github.io/app-document-studio/` )->a( n = `target` v = `_blank` ).
    bar->tag( `Link` )->a( n = `text` v = `Docs` )->a( n = `href` v = `https://abap-documents.github.io/docs/` )->a( n = `target` v = `_blank` ).
    DATA(body) = page->ele( `VBox`
        )->a( n = `class` v = `sapUiResponsiveContentPadding` ).
    body->tag( `MessageStrip`
        )->a( n = `text` v = client->_bind( mv_status )
        )->a( n = `type` v = client->_bind( mv_type )
        )->a( n = `showIcon` v = `true`
        )->a( n = `class` v = `sapUiSmallMarginBottom` ).
    DATA(grid) = body->ele( n = `Grid` ns = `l`
        )->a( n = `defaultSpan` v = `XL6 L6 M12 S12`
        )->a( n = `hSpacing` v = `1`
        )->a( n = `vSpacing` v = `1`
        )->a( n = `containerQuery` v = `true` ).
    DATA(left) = grid->ele( `Panel`
        )->a( n = `headerText` v = `Template` ).
    DATA(right) = grid->ele( `Panel`
        )->a( n = `headerText` v = `Formatted preview` ).
    left->tag( `Label`
        )->a( n = `text` v = COND #( WHEN mv_frame = abap_true THEN `Report or email title` ELSE `Block name` )
        )->a( n = `labelFor` v = `blockName`
        )->a( n = `width` v = `100%`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).
    left->tag( `Input`
        )->a( n = `id` v = `blockName`
        )->a( n = `value` v = client->_bind( mv_name ) ).
    left->tag( `Label`
        )->a( n = `text` v = `Language key`
        )->a( n = `labelFor` v = `language`
        )->a( n = `width` v = `100%`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).
    left->tag( `Input`
        )->a( n = `id` v = `language`
        )->a( n = `value` v = client->_bind( mv_language )
        )->a( n = `maxLength` v = `5` ).
    left->tag( `Label`
        )->a( n = `text` v = `One paragraph per line`
        )->a( n = `labelFor` v = `source`
        )->a( n = `width` v = `100%`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).
    left->tag( `TextArea`
        )->a( n = `id` v = `source`
        )->a( n = `value` v = client->_bind( mv_source )
        )->a( n = `width` v = `100%`
        )->a( n = `rows` v = `10` ).
    IF mv_frame = abap_true.
      " a( ) still points at the text area just added
      left->a( n = `change` v = client->_event( `PREVIEW` ) ).
    ENDIF.
    left->tag( `Text`
        )->a( n = `text` v = `Prefix a line with # for a heading, - for a list, * for bold, / for italic or _ for underline. Use a space after the prefix.` ).
    left->tag( `Label`
        )->a( n = `text` v = `Values (one NAME=value per line)`
        )->a( n = `labelFor` v = `values`
        )->a( n = `width` v = `100%`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).
    left->tag( `TextArea`
        )->a( n = `id` v = `values`
        )->a( n = `value` v = client->_bind( mv_values )
        )->a( n = `width` v = `100%`
        )->a( n = `rows` v = `5` ).
    IF mv_frame = abap_true.
      left->a( n = `change` v = client->_event( `PREVIEW` ) ).
    ENDIF.
    left->tag( `CheckBox`
        )->a( n = `text` v = `Email frame`
        )->a( n = `selected` v = client->_bind( mv_frame )
        )->a( n = `select` v = client->_event( `FRAME` ) ).
    IF mv_frame = abap_true.
      left->tag( `CheckBox` )->a( n = `text` v = `Ocean theme` )->a( n = `selected` v = client->_bind( mv_ocean ) )->a( n = `select` v = client->_event( `PREVIEW` ) ).
      left->tag( `Label`
          )->a( n = `text` v = `Logo content ID (optional)`
          )->a( n = `labelFor` v = `logo`
          )->a( n = `width` v = `100%`
          )->a( n = `class` v = `sapUiSmallMarginTop` ).
      left->tag( `Input`
          )->a( n = `id` v = `logo`
          )->a( n = `value` v = client->_bind( mv_logo ) ).
      left->tag( `Label`
          )->a( n = `text` v = `Button caption`
          )->a( n = `labelFor` v = `action`
          )->a( n = `width` v = `100%`
          )->a( n = `class` v = `sapUiSmallMarginTop` ).
      left->tag( `Input`
          )->a( n = `id` v = `action`
          )->a( n = `value` v = client->_bind( mv_action ) ).
      left->tag( `Label`
          )->a( n = `text` v = `Button link (https://)`
          )->a( n = `labelFor` v = `link`
          )->a( n = `width` v = `100%`
          )->a( n = `class` v = `sapUiSmallMarginTop` ).
      left->tag( `Input`
          )->a( n = `id` v = `link`
          )->a( n = `value` v = client->_bind( mv_link ) ).
    ENDIF.
    IF mv_frame = abap_true.
      " FormattedText drops div and style: the frame lost its title color and its button.
      right->tag( n = `HTML` ns = `core`
          )->a( n = `content` v = client->_bind( mv_preview ) ).
    ELSE.
      right->tag( `FormattedText`
          )->a( n = `htmlText` v = client->_bind( mv_html )
          )->a( n = `class` v = `sapUiSmallMarginBottom` ).
    ENDIF.
    right->tag( `Label`
        )->a( n = `text` v = `Plain text`
        )->a( n = `labelFor` v = `plain`
        )->a( n = `width` v = `100%`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).
    right->tag( `TextArea`
        )->a( n = `id` v = `plain`
        )->a( n = `value` v = client->_bind( mv_plain )
        )->a( n = `width` v = `100%`
        )->a( n = `rows` v = `7`
        )->a( n = `editable` v = `false` ).
    right->tag( `Label`
        )->a( n = `text` v = `HTML fragment`
        )->a( n = `labelFor` v = `html`
        )->a( n = `width` v = `100%`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).
    right->tag( `TextArea`
        )->a( n = `id` v = `html`
        )->a( n = `value` v = client->_bind( mv_html )
        )->a( n = `width` v = `100%`
        )->a( n = `rows` v = `6`
        )->a( n = `editable` v = `false` ).
    left = body->ele( `Panel`
        )->a( n = `headerText` v = `Versions in this session` ).
    left->tag( `Label`
        )->a( n = `text` v = `Version number`
        )->a( n = `labelFor` v = `revision`
        )->a( n = `width` v = `100%`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).
    left->tag( `Input`
        )->a( n = `id` v = `revision`
        )->a( n = `value` v = client->_bind( mv_revision ) ).
    left->tag( `Button`
        )->a( n = `text` v = `Restore`
        )->a( n = `press` v = client->_event( `RESTORE` ) ).
    left->tag( `Button`
        )->a( n = `text` v = `Append to current text`
        )->a( n = `press` v = client->_event( `INSERT` ) ).
    DATA(list) = left->ele( `Table`
        )->a( n = `items` v = client->_bind( mt_versions )
        )->a( n = `noDataText` v = `No entries`
        )->a( n = `growing` v = `true`
        )->a( n = `growingThreshold` v = `30` ).
    node = list->ele( `columns` ).
    DATA(cell) = node->ele( `Column` ).
    cell->tag( `Text`
        )->a( n = `text` v = `Version` ).
    cell = node->ele( `Column`
        )->a( n = `minScreenWidth` v = `Tablet`
        )->a( n = `demandPopin` v = `true` ).
    cell->tag( `Text`
        )->a( n = `text` v = `Block` ).
    cell = node->ele( `Column`
        )->a( n = `minScreenWidth` v = `Tablet`
        )->a( n = `demandPopin` v = `true` ).
    cell->tag( `Text`
        )->a( n = `text` v = `Language` ).
    node = list->ele( `items` ).
    cell = node->ele( `ColumnListItem` ).
    node = cell->ele( `cells` ).
    node->tag( `Text`
        )->a( n = `text` v = `{ID}` ).
    node->tag( `Text`
        )->a( n = `text` v = `{NAME}` ).
    node->tag( `Text`
        )->a( n = `text` v = `{LANGUAGE}` ).

    client->view_display( view->stringify( ) ).
  ENDMETHOD.
ENDCLASS.
