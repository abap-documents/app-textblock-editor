CLASS zabapdoc_cl_adoc_tb_pdf DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    CLASS-METHODS render IMPORTING block TYPE REF TO zabapdoc_cl_adoc_textblocks
      RETURNING VALUE(result) TYPE xstring.
ENDCLASS.

CLASS zabapdoc_cl_adoc_tb_pdf IMPLEMENTATION.
  METHOD render.
    DATA pdf TYPE REF TO zabapdoc_cl_adoc_pdf.
    pdf = zabapdoc_cl_adoc_pdf=>create( ).
    DATA layout TYPE REF TO zabapdoc_cl_adoc_pdf_layout.
    CREATE OBJECT layout TYPE zabapdoc_cl_adoc_pdf_layout EXPORTING PDF = pdf.
    DATA temp1 TYPE zabapdoc_cl_adoc_textblocks=>ty_lines.
    temp1 = block->document_lines( ).
    DATA p LIKE LINE OF temp1.
    LOOP AT temp1 INTO p.
      DATA body LIKE p-tdline.
      body = p-tdline.
      IF p-tdformat = `H1`.
        layout->set_font( font = pdf->font( `Helvetica-Bold` ) size = 16 ).
      ELSE.
        layout->set_font( font = pdf->font( ) size = 10 ).
      ENDIF.
      layout->rich_text( body ).
    ENDLOOP.
    layout->finish( ).
    result = pdf->render( ).
  ENDMETHOD.
ENDCLASS.
