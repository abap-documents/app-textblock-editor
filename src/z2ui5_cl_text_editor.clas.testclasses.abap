CLASS ltcl_app DEFINITION DEFERRED.
CLASS z2ui5_cl_text_editor DEFINITION LOCAL FRIENDS ltcl_app.

CLASS ltcl_app DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS example FOR TESTING.
    METHODS outputs FOR TESTING.
ENDCLASS.

CLASS ltcl_app IMPLEMENTATION.
  METHOD example.
    DATA app TYPE REF TO z2ui5_cl_text_editor.
    CREATE OBJECT app TYPE z2ui5_cl_text_editor.
    app->example( ).
    app->mv_type = `Success`.
    app->refresh( ).
    cl_abap_unit_assert=>assert_not_initial( app->mv_status ).
    cl_abap_unit_assert=>assert_char_cp( act = app->mv_html exp = `*<h1>Order 4711</h1>*<ul>*` ).
    app->save( ).
    app->mv_language = `DE`.
    app->mv_source = `# Auftrag &ORDER&`.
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
ENDCLASS.
