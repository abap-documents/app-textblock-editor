CLASS zabapdoc_cl_adoc_tb_docx DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    CLASS-METHODS render IMPORTING block TYPE REF TO zabapdoc_cl_adoc_textblocks
      RETURNING VALUE(result) TYPE xstring.
ENDCLASS.

CLASS zabapdoc_cl_adoc_tb_docx IMPLEMENTATION.
  METHOD render.
    DATA doc TYPE REF TO zabapdoc_cl_adoc_docx_doc.
    doc = zabapdoc_cl_adoc_docx=>create( ).
    DATA temp1 TYPE zabapdoc_cl_adoc_textblocks=>ty_lines.
    temp1 = block->document_lines( ).
    DATA p LIKE LINE OF temp1.
    LOOP AT temp1 INTO p.
      DATA body LIKE p-tdline.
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
