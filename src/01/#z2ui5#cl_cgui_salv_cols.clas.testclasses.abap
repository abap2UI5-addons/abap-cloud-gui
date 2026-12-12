CLASS ltcl_test DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_s_item,
        item   TYPE n LENGTH 3,
        name   TYPE c LENGTH 20,
        weight TYPE i,
      END OF ty_s_item.
    TYPES BEGIN OF ty_s_order.
    INCLUDE TYPE ty_s_item.
    TYPES   amount TYPE i.
    TYPES END OF ty_s_order.

    METHODS columns_of_the_line FOR TESTING.
    METHODS columns_of_an_include FOR TESTING.
    METHODS column_settings FOR TESTING.
    METHODS no_such_column FOR TESTING.
    METHODS settings_of_the_table FOR TESTING.

ENDCLASS.


CLASS ltcl_test IMPLEMENTATION.

  METHOD columns_of_the_line.

    DATA ls_item TYPE ty_s_item.

    DATA(lo_columns) = NEW /z2ui5/cl_cgui_salv_cols( ls_item ).
    DATA(lt_column) = lo_columns->get( ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_column ) ).
    cl_abap_unit_assert=>assert_equals( exp = 'WEIGHT'
                                        act = lt_column[ 3 ]-columnname ).
    cl_abap_unit_assert=>assert_equals( exp = `NAME`
                                        act = lt_column[ 2 ]-r_column->get_columnname( ) ).

    " set_column_position( ) moves the column - the order of the grid
    lo_columns->set_column_position( columnname = 'weight'
                                     position   = 1 ).
    lt_column = lo_columns->get( ).
    cl_abap_unit_assert=>assert_equals( exp = 'WEIGHT'
                                        act = lt_column[ 1 ]-columnname ).
    cl_abap_unit_assert=>assert_equals( exp = 'NAME'
                                        act = lt_column[ 3 ]-columnname ).

  ENDMETHOD.

  METHOD columns_of_an_include.

    DATA ls_order TYPE ty_s_order.

    DATA(lo_columns) = NEW /z2ui5/cl_cgui_salv_cols( ls_order ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lo_columns->get( ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `NAME`
                                        act = lo_columns->get_column( 'NAME' )->get_columnname( ) ).

  ENDMETHOD.

  METHOD column_settings.

    DATA ls_item TYPE ty_s_item.

    DATA(lo_column) = NEW /z2ui5/cl_cgui_salv_cols( ls_item )->get_column( 'weight' ).
    lo_column->set_long_text( 'Weight (g)' ).
    lo_column->set_cell_type( /z2ui5/if_cgui_salv_c=>cell_type-hotspot ).
    lo_column->set_visible( abap_false ).
    cl_abap_unit_assert=>assert_equals( exp = `Weight (g)`
                                        act = lo_column->get_long_text( ) ).
    cl_abap_unit_assert=>assert_true( lo_column->mv_hotspot ).
    cl_abap_unit_assert=>assert_false( lo_column->is_visible( ) ).
    lo_column->set_zero( abap_false ).
    lo_column->set_alignment( /z2ui5/if_cgui_salv_c=>alignment-right ).
    cl_abap_unit_assert=>assert_true( lo_column->mv_no_zero ).
    cl_abap_unit_assert=>assert_equals( exp = `R`
                                        act = lo_column->mv_just ).

  ENDMETHOD.

  METHOD no_such_column.

    DATA ls_item TYPE ty_s_item.

    TRY.
        NEW /z2ui5/cl_cgui_salv_cols( ls_item )->get_column( 'PRICE' ).
        cl_abap_unit_assert=>fail( `a column that is not there - cx_salv_not_found` ).
      CATCH /z2ui5/cx_cgui_salv INTO DATA(lx_salv).
        cl_abap_unit_assert=>assert_equals( exp = `No column PRICE`
                                            act = lx_salv->get_text( ) ).
    ENDTRY.

  ENDMETHOD.

  METHOD settings_of_the_table.

    DATA(lo_settings) = NEW /z2ui5/cl_cgui_salv_config( ).
    lo_settings->set_list_header( 'Packing list' ).
    lo_settings->add_function( name = 'weigh'
                               text = 'Weigh' ).
    lo_settings->add_function( name = 'WEIGH'
                               text = 'Weigh again' ).
    lo_settings->set_selection_mode( /z2ui5/if_cgui_salv_c=>selection_mode-multiple ).
    cl_abap_unit_assert=>assert_equals( exp = `Packing list`
                                        act = lo_settings->get_list_header( ) ).
    " a function added twice is there once, as added the last time
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lo_settings->mt_function ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Weigh again`
                                        act = lo_settings->mt_function[ 1 ]-text ).
    " sorts in their order, totals - a minimum has no counterpart
    lo_settings->add_sort( 'name' ).
    lo_settings->add_sort( columnname = 'item'
                           position   = 1
                           sequence   = /z2ui5/if_cgui_salv_c=>sort-sort_down
                           subtotal   = abap_true ).
    cl_abap_unit_assert=>assert_equals( exp = `ITEM`
                                        act = lo_settings->mt_sort[ 1 ]-columnname ).
    cl_abap_unit_assert=>assert_true( lo_settings->mt_sort[ 1 ]-descending ).
    cl_abap_unit_assert=>assert_true( lo_settings->mt_sort[ 1 ]-subtotal ).
    lo_settings->add_aggregation( 'weight' ).
    lo_settings->add_aggregation( columnname  = 'item'
                                  aggregation = /z2ui5/if_cgui_salv_c=>aggregation-minimum ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( `WEIGHT` ) )
                                        act = lo_settings->mt_aggregation ).
    " no grid shown yet - no rows selected
    cl_abap_unit_assert=>assert_initial( lo_settings->get_selected_rows( ) ).

  ENDMETHOD.

ENDCLASS.
