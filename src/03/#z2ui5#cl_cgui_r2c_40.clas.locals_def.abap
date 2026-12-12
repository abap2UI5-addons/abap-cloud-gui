CLASS lcl_menu DEFINITION.
  PUBLIC SECTION.
    INTERFACES if_serializable_object.
    METHODS on_sapevent FOR EVENT sapevent OF /z2ui5/cl_cgui_html_viewer
      IMPORTING action.
ENDCLASS.
