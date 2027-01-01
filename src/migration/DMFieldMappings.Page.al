page 60103 "DM Field Mappings"
{
    Caption = 'Field Mappings';
    PageType = List;
    SourceTable = "DM Field Mapping";
    SourceTableView = sorting("Profile Code", "Table Mapping Entry No.", "Line No.");
    UsageCategory = None;
    ApplicationArea = All;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Source Field No."; Rec."Source Field No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the field number to read from the source table.';
                }
                field(SourceFieldName; SourceFieldName)
                {
                    ApplicationArea = All;
                    Caption = 'Source Field';
                    Editable = false;
                    ToolTip = 'Specifies the name of the source field.';
                }
                field("Destination Field No."; Rec."Destination Field No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the field number to write to in the destination table.';
                }
                field(DestinationFieldName; DestinationFieldName)
                {
                    ApplicationArea = All;
                    Caption = 'Destination Field';
                    Editable = false;
                    ToolTip = 'Specifies the name of the destination field.';
                }
                field(Enabled; Rec.Enabled)
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies whether this field mapping is included.';
                }
            }
        }
    }

    procedure SetTableMapping(ProfileCode: Code[20]; TableMappingEntryNo: Integer)
    begin
        Rec.SetRange("Profile Code", ProfileCode);
        Rec.SetRange("Table Mapping Entry No.", TableMappingEntryNo);
    end;

    trigger OnAfterGetRecord()
    var
        FieldMetadata: Record Field;
        TableMapping: Record "DM Table Mapping";
    begin
        SourceFieldName := '';
        DestinationFieldName := '';
        if not TableMapping.Get(Rec."Profile Code", Rec."Table Mapping Entry No.") then
            exit;

        FieldMetadata.SetRange(TableNo, TableMapping."Source Table ID");
        FieldMetadata.SetRange("No.", Rec."Source Field No.");
        if FieldMetadata.FindFirst() then
            SourceFieldName := GetFieldName(FieldMetadata);

        FieldMetadata.Reset();
        FieldMetadata.SetRange(TableNo, TableMapping."Destination Table ID");
        FieldMetadata.SetRange("No.", Rec."Destination Field No.");
        if FieldMetadata.FindFirst() then
            DestinationFieldName := GetFieldName(FieldMetadata);
    end;

    local procedure GetFieldName(FieldMetadata: Record Field): Text[80]
    begin
        if FieldMetadata."Field Caption" <> '' then
            exit(FieldMetadata."Field Caption");
        exit(FieldMetadata.FieldName);
    end;

    var
        SourceFieldName: Text[80];
        DestinationFieldName: Text[80];
}
