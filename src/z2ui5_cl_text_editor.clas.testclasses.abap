CLASS ltcl_app DEFINITION DEFERRED.
CLASS z2ui5_cl_text_editor DEFINITION LOCAL FRIENDS ltcl_app.

CLASS ltcl_app DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS example FOR TESTING.
    METHODS upload_with_bom FOR TESTING.
    METHODS upload_from_windows FOR TESTING.
    METHODS upload_refused FOR TESTING.
    METHODS outputs FOR TESTING.
    METHODS text_block_as_before FOR TESTING.
    METHODS email_frame_as_html_editor FOR TESTING.
    METHODS frame_keeps_text_and_files FOR TESTING.
    METHODS frame_link_refused FOR TESTING.
    METHODS frame_preview FOR TESTING.
    METHODS values_with_crlf FOR TESTING.
    METHODS status_without_fields FOR TESTING.
    METHODS append_version FOR TESTING.
    METHODS version_limit FOR TESTING.
    METHODS second_input IMPORTING app TYPE REF TO z2ui5_cl_text_editor.
ENDCLASS.

CLASS ltcl_app IMPLEMENTATION.
  METHOD upload_with_bom.
    " EF BB BF in front of two lines with CRLF: a text file as Notepad saves it as UTF-8
    DATA app TYPE REF TO z2ui5_cl_text_editor.
    CREATE OBJECT app TYPE z2ui5_cl_text_editor.
    app->example( ).
    app->mv_upload = `data:text/plain;base64,77u/IyBPcmRlciAmT1JERVImDQpEZWFyIGN1c3RvbWVyDQo=`.
    app->mv_source = app->uploaded_text( ).
    app->mv_values = `ORDER=4711`.
    app->mv_type = `Success`.
    app->refresh( ).
    cl_abap_unit_assert=>assert_equals( act = app->mv_html exp = `<h1>Order 4711</h1><p>Dear customer</p>` ).
  ENDMETHOD.

  METHOD upload_from_windows.
    " An older editor saves in the code page of Windows: no UTF-8 as soon as the text holds an umlaut or a euro sign.
    DATA app TYPE REF TO z2ui5_cl_text_editor.
    CREATE OBJECT app TYPE z2ui5_cl_text_editor.
    app->example( ).
    app->mv_upload = `data:text/plain;base64,R3L232UgliA1IIANCg==`.
    app->open_text( ).
    DATA temp1 TYPE xstring.
    temp1 = `4772C3B6C39F6520E28093203520E282AC0D0A`.
    cl_abap_unit_assert=>assert_equals( act = app->mv_source
                                        exp = z2ui5_cl_utk_util_context=>conv_get_string_by_xstring(
                                            temp1 ) ).
  ENDMETHOD.

  METHOD upload_refused.
    " UTF-16, an empty file and a text that is too long: the current text stays, the message says what to do.
    DATA app TYPE REF TO z2ui5_cl_text_editor.
    CREATE OBJECT app TYPE z2ui5_cl_text_editor.
    app->example( ).
    DATA before LIKE app->mv_source.
    before = app->mv_source.
    DATA long TYPE string.
    long = z2ui5_cl_utk_util_context=>conv_encode_x_base64(
        z2ui5_cl_utk_util_context=>conv_get_xstring_by_string( repeat( val = `x` occ = 50001 ) ) ).
    DATA temp1 TYPE string_table.
    CLEAR temp1.
    INSERT `//5IAGUAbABsAG8A` INTO TABLE temp1.
    INSERT `77u/` INTO TABLE temp1.
    INSERT long INTO TABLE temp1.
    DATA temp2 LIKE temp1.
    temp2 = temp1.
    DATA file LIKE LINE OF temp2.
    LOOP AT temp2 INTO file.
      app->mv_upload = |data:text/plain;base64,{ file }|.
      TRY.
          app->open_text( ).
          cl_abap_unit_assert=>fail( file ).
          DATA error TYPE REF TO z2ui5_cx_utk_util_error.
        CATCH z2ui5_cx_utk_util_error INTO error.
          cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = `*open*` ).
      ENDTRY.
      cl_abap_unit_assert=>assert_equals( act = app->mv_source exp = before ).
    ENDLOOP.
  ENDMETHOD.

  METHOD example.
    DATA app TYPE REF TO z2ui5_cl_text_editor.
    CREATE OBJECT app TYPE z2ui5_cl_text_editor.
    app->example( ).
    app->mv_type = `Success`.
    app->refresh( ).
    cl_abap_unit_assert=>assert_not_initial( app->mv_status ).
    cl_abap_unit_assert=>assert_char_cp( act = app->mv_html exp = `*<h1>Order 4711</h1>*<ul>*` ).
    app->save( ).
    app->mv_language = `EN-US`.
    app->mv_source = `# Purchase order &ORDER&`.
    app->save( ).
    app->mv_revision = `1`.
    app->restore( ).
    cl_abap_unit_assert=>assert_equals( act = app->mv_language exp = `EN` ).
    cl_abap_unit_assert=>assert_equals( act = lines( app->history ) exp = 2 ).
  ENDMETHOD.

  METHOD outputs.
    DATA app TYPE REF TO z2ui5_cl_text_editor.
    CREATE OBJECT app TYPE z2ui5_cl_text_editor.
    app->example( ).
    app->mv_values = |ORDER=1\nCUSTOMER=A & B\nLOCATION=Here|.
    app->refresh( ).
    cl_abap_unit_assert=>assert_char_cp( act = app->mv_html exp = `*A &amp; B*` ).
    cl_abap_unit_assert=>assert_not_initial( zabapdoc_cl_adoc_tb_pdf=>render( app->build( ) ) ).
    cl_abap_unit_assert=>assert_not_initial( zabapdoc_cl_adoc_tb_docx=>render( app->build( ) ) ).
  ENDMETHOD.

  METHOD values_with_crlf.
    " Lines pasted or handed over with CRLF, an empty and a blank line between them
    DATA app TYPE REF TO z2ui5_cl_text_editor.
    CREATE OBJECT app TYPE z2ui5_cl_text_editor.
    app->example( ).
    app->mv_source = `&A&-&B&`.
    app->mv_values = |A=1\r\n\r\n  \r\nB=2\r\n|.
    app->refresh( ).
    cl_abap_unit_assert=>assert_equals( act = app->mv_plain exp = `1-2` ).
    app->mv_values = |A=1\nB|.
    TRY.
        app->refresh( ).
        cl_abap_unit_assert=>fail( ).
        DATA error TYPE REF TO z2ui5_cx_utk_util_error.
      CATCH z2ui5_cx_utk_util_error INTO error.
        cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = `*NAME=value*` ).
    ENDTRY.
  ENDMETHOD.

  METHOD status_without_fields.
    DATA app TYPE REF TO z2ui5_cl_text_editor.
    CREATE OBJECT app TYPE z2ui5_cl_text_editor.
    app->example( ).
    app->mv_source = `Hello`.
    app->refresh( ).
    cl_abap_unit_assert=>assert_equals( act = app->mv_status exp = `ORDER_CONFIRMATION / EN / 1 paragraph` ).
  ENDMETHOD.

  METHOD append_version.
    DATA app TYPE REF TO z2ui5_cl_text_editor.
    CREATE OBJECT app TYPE z2ui5_cl_text_editor.
    app->example( ).
    app->mv_source = `Hello`.
    app->save( ).
    app->restore( abap_true ).
    cl_abap_unit_assert=>assert_equals( act = app->mv_source exp = |Hello\nHello| ).
    " nothing to append to: the text is the version, without an empty first paragraph
    CLEAR app->mv_source.
    app->restore( abap_true ).
    cl_abap_unit_assert=>assert_equals( act = app->mv_source exp = `Hello` ).
    app->mv_revision = `2`.
    TRY.
        app->restore( ).
        cl_abap_unit_assert=>fail( ).
        DATA error TYPE REF TO z2ui5_cx_utk_util_error.
      CATCH z2ui5_cx_utk_util_error INTO error.
        cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = `*existing version*` ).
    ENDTRY.
  ENDMETHOD.

  METHOD version_limit.
    DATA app TYPE REF TO z2ui5_cl_text_editor.
    CREATE OBJECT app TYPE z2ui5_cl_text_editor.
    app->example( ).
    app->mv_source = repeat( val = `x` occ = 50001 ).
    TRY.
        app->save( ).
        cl_abap_unit_assert=>fail( ).
        DATA too_long TYPE REF TO z2ui5_cx_utk_util_error.
      CATCH z2ui5_cx_utk_util_error INTO too_long.
        " the reason is the length, not the number of versions
        cl_abap_unit_assert=>assert_char_cp( act = too_long->get_text( ) exp = `*50000 characters*` ).
    ENDTRY.
    app->mv_source = `Hello`.
    DO 50 TIMES.
      app->save( ).
    ENDDO.
    TRY.
        app->save( ).
        cl_abap_unit_assert=>fail( ).
        DATA too_many TYPE REF TO z2ui5_cx_utk_util_error.
      CATCH z2ui5_cx_utk_util_error INTO too_many.
        cl_abap_unit_assert=>assert_char_cp( act = too_many->get_text( ) exp = `*50 versions*` ).
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( act = lines( app->history ) exp = 50 ).
  ENDMETHOD.

  METHOD second_input.
    app->mv_name = `Ready & waiting`.
    app->mv_values = |ORDER=1\nCUSTOMER=A & B\nLOCATION=Here|.
  ENDMETHOD.

  METHOD text_block_as_before.
    " What z2ui5_cl_text_editor 0.5.0 produced for these inputs, recorded from that class.
    DATA app TYPE REF TO z2ui5_cl_text_editor.
    CREATE OBJECT app TYPE z2ui5_cl_text_editor.
    app->example( ).
    app->refresh( ).
    cl_abap_unit_assert=>assert_equals( act = app->mv_name exp = `ORDER_CONFIRMATION` ).
    cl_abap_unit_assert=>assert_equals(
      act = app->mv_html
      exp = |<h1>Order 4711</h1><p>Dear Alex Miller,</p><p>Your order is ready for collection.</p><ul><li>Bring your order number.</li><li>Meet us at Dock 4.</li>| &&
            |</ul>| ).
    cl_abap_unit_assert=>assert_equals( act = app->mv_status
                                        exp = `ORDER_CONFIRMATION / EN / 5 paragraphs / Fields CUSTOMER, LOCATION, ORDER` ).
    second_input( app ).
    app->refresh( ).
    cl_abap_unit_assert=>assert_equals(
      act = app->mv_html
      exp = `<h1>Order 1</h1><p>Dear A &amp; B,</p><p>Your order is ready for collection.</p><ul><li>Bring your order number.</li><li>Meet us at Here.</li></ul>` ).
  ENDMETHOD.

  METHOD email_frame_as_html_editor.
    " What z2ui5_cl_html_editor 0.5.0 of app-html-editor produced for these inputs,
    " recorded from that class; the button is that of abap-html 0.3.1.
    DATA app TYPE REF TO z2ui5_cl_text_editor.
    CREATE OBJECT app TYPE z2ui5_cl_text_editor.
    app->mv_frame = abap_true.
    app->example( ).
    app->refresh( ).
    cl_abap_unit_assert=>assert_equals( act = app->mv_name exp = `Dispatch notice` ).
    cl_abap_unit_assert=>assert_equals( act = app->mv_action exp = `Open order` ).
    cl_abap_unit_assert=>assert_equals(
      act = app->mv_html
      exp = |<div style="max-width:680px;margin:auto;font:16px/1.5 Arial,sans-serif;color:#243745"><h2 style="color:#963742">Dispatch notice</h2></div><h1>| &&
            |Order 4711</h1><p>Dear Alex Miller,</p><p>Your order is ready for collection.</p><ul><li>Bring your order number.</li><li>Meet us at Dock 4.</li></ul>| &&
            |<div style="max-width:680px;margin:auto;font:16px/1.5 Arial,sans-serif;color:#243745"></div>| ).
    cl_abap_unit_assert=>assert_equals( act = app->mv_status
                                        exp = `Dispatch notice / EN / 5 paragraphs / Fields CUSTOMER, LOCATION, ORDER` ).
    second_input( app ).
    app->mv_ocean = abap_true.
    app->mv_logo = `logo1`.
    app->mv_action = `Track <order>`.
    app->mv_link = `https://example.org/o/1?a=1&b=2`.
    app->refresh( ).
    cl_abap_unit_assert=>assert_equals(
      act = app->mv_html
      exp = |<div style="max-width:680px;margin:auto;font:16px/1.5 Arial,sans-serif;color:#243745">| &&
            |<img style="max-width:100%;height:auto" alt="Logo" src="cid:logo1"><h2 style="color:#13566D">Ready &amp; waiting</h2></div><h1>Order 1</h1><p>| &&
            |Dear A &amp; B,</p><p>Your order is ready for collection.</p><ul><li>Bring your order number.</li><li>Meet us at Here.</li></ul>| &&
            |<div style="max-width:680px;margin:auto;font:16px/1.5 Arial,sans-serif;color:#243745">| &&
            |<table role="presentation" style="border-collapse:separate"><tr><td style="background:#13566D;mso-padding-alt:10px">| &&
            |<a style="display:inline-block;padding:10px;font:16px/1.5 Arial,sans-serif;color:#ffffff;text-decoration:none" | &&
            |href="https://example.org/o/1?a=1&amp;b=2">Track &lt;order&gt;</a></td></tr></table></div>| ).
  ENDMETHOD.

  METHOD frame_link_refused.
    DATA app TYPE REF TO z2ui5_cl_text_editor.
    CREATE OBJECT app TYPE z2ui5_cl_text_editor.
    app->mv_frame = abap_true.
    app->example( ).
    app->mv_link = `http://example.org/orders/4711`.
    app->mv_type = `Success`.
    app->refresh( ).
    cl_abap_unit_assert=>assert_equals( act = app->mv_type exp = `Warning` ).
    cl_abap_unit_assert=>assert_char_cp( act = app->mv_status exp = `The button has no link*` ).
    app->mv_link = `https://example.org/orders/4711`.
    app->mv_type = `Success`.
    app->refresh( ).
    cl_abap_unit_assert=>assert_equals( act = app->mv_type exp = `Success` ).
  ENDMETHOD.

  METHOD frame_preview.
    " the message is the document of an isolated frame, so its markup is escaped in the attribute
    DATA app TYPE REF TO z2ui5_cl_text_editor.
    CREATE OBJECT app TYPE z2ui5_cl_text_editor.
    app->mv_frame = abap_true.
    app->example( ).
    app->mv_link = `https://example.org/?a=1&b="2"`.
    app->refresh( ).
    cl_abap_unit_assert=>assert_char_cp( act = app->mv_preview exp = `<iframe *sandbox=""*srcdoc="&lt;div style=&quot;max-width*Open order*"></iframe>` ).
    cl_abap_unit_assert=>assert_equals( act = count( val = app->mv_preview sub = `<` ) exp = 2 ).
  ENDMETHOD.

  METHOD frame_keeps_text_and_files.
    DATA app TYPE REF TO z2ui5_cl_text_editor.
    CREATE OBJECT app TYPE z2ui5_cl_text_editor.
    app->example( ).
    app->refresh( ).
    DATA block LIKE app->mv_html.
    block = app->mv_html.
    DATA plain LIKE app->mv_plain.
    plain = app->mv_plain.
    app->mv_frame = abap_true.
    app->refresh( ).
    " the frame goes around the block; the plain text and the files do not have it
    cl_abap_unit_assert=>assert_char_cp( act = app->mv_html exp = |*</h2></div>{ block }<div*| ).
    cl_abap_unit_assert=>assert_equals( act = app->mv_plain exp = plain ).
    cl_abap_unit_assert=>assert_not_initial( zabapdoc_cl_adoc_tb_pdf=>render( app->build( ) ) ).
    cl_abap_unit_assert=>assert_not_initial( zabapdoc_cl_adoc_tb_docx=>render( app->build( ) ) ).
    app->mv_frame = abap_false.
    app->refresh( ).
    cl_abap_unit_assert=>assert_equals( act = app->mv_html exp = block ).
  ENDMETHOD.
ENDCLASS.
