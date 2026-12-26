CLASS zabapdoc_cl_adoc_tb_docx DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    CLASS-METHODS render IMPORTING block TYPE REF TO zabapdoc_cl_adoc_textblocks
      RETURNING VALUE(result) TYPE xstring.
ENDCLASS.

CLASS zabapdoc_cl_adoc_tb_docx IMPLEMENTATION.
  METHOD render.
    DATA doc TYPE REF TO zabapdoc_cl_adoc_docx_doc.
    DATA temp1 TYPE zabapdoc_cl_adoc_textblocks=>ty_lines.
    DATA p LIKE LINE OF temp1.
    DATA body LIKE p-tdline.
    doc = zabapdoc_cl_adoc_docx=>create( ).
    temp1 = block->document_lines( ).
    LOOP AT temp1 INTO p.
      body = p-tdline.
      IF p-tdformat = `H1`.
        doc->heading( body ).
      ELSE.
        doc->paragraph( body ).
      ENDIF.
    ENDLOOP.
    result = doc->render( ).
  ENDMETHOD.
ENDCLASS.
