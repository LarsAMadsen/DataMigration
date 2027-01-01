page 60102 "DM Table Mappings"
{
    Caption = 'Table Mappings';
    PageType = List;
    SourceTable = "DM Table Mapping";
    UsageCategory = None;
    ApplicationArea = All;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Source Table ID"; Rec."Source Table ID")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the table ID to read from the source tenant.';
                }
                field(SourceTableName; SourceTableName)
                {
                    ApplicationArea = All;
                    Caption = 'Source Table';
                    Editable = false;
                    ToolTip = 'Specifies the name of the source table.';
                }
                field("Destination Table ID"; Rec."Destination Table ID")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the table ID to write to in the destination tenant.';
                }
                field(DestinationTableName; DestinationTableName)
                {
                    ApplicationArea = All;
                    Caption = 'Destination Table';
                    Editable = false;
                    ToolTip = 'Specifies the name of the destination table.';
                }
                field(Enabled; Rec.Enabled)
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies whether this table mapping is included.';
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ExportJson)
            {
                ApplicationArea = All;
                Caption = 'Export JSON';
                Image = Export;
                ToolTip = 'Export this table mapping as a JSON file.';

                trigger OnAction()
                var
                    CompanyMapping: Record "DM Company Mapping";
                    CompanyMappingLookup: Page "DM Company Mapping Lookup";
                    Transfer: Codeunit "DM JSON Transfer";
                    TempBlob: Codeunit "Temp Blob";
                    Payload: JsonObject;
                    FileOutStream: OutStream;
                    FileInStream: InStream;
                    JsonText: Text;
                    FileName: Text;
                    NextPosition: Text;
                    HasMore: Boolean;
                    CurrentBatchNo: Integer;
                begin
                    CurrPage.Update(true);
                    if Rec."Entry No." = 0 then
                        Error(SaveMappingFirstErr);

                    if Rec."Export Company Line No." = 0 then begin
                        CompanyMappingLookup.SetProfile(Rec."Profile Code");
                        CompanyMappingLookup.LookupMode(true);
                        if CompanyMappingLookup.RunModal() <> Action::LookupOK then
                            exit;
                        CompanyMappingLookup.GetSelectedCompanyMapping(CompanyMapping);
                    end else
                        if not CompanyMapping.Get(Rec."Profile Code", Rec."Export Company Line No.") then
                            Error(ExportStateInvalidErr);

                    CurrentBatchNo := Rec."Export Batch No." + 1;
                    JsonText := Transfer.ExportTableMapping(
                        Rec."Profile Code",
                        Rec."Entry No.",
                        CompanyMapping."Line No.",
                        Rec."Export Next Position");
                    if not Payload.ReadFrom(JsonText) then
                        Error(InvalidExportErr);
                    HasMore := Payload.GetBoolean('hasMore');
                    NextPosition := Payload.GetText('nextPosition');
                    if HasMore and (NextPosition = '') then
                        Error(InvalidExportErr);
                    if HasMore and (StrLen(NextPosition) > MaxStrLen(Rec."Export Next Position")) then
                        Error(ContinuationTooLongErr);

                    FileName := StrSubstNo('%1_%2_%3_batch_%4.json',
                        Rec."Profile Code",
                        Rec."Entry No.",
                        CompanyMapping."Line No.",
                        CurrentBatchNo);
                    TempBlob.CreateOutStream(FileOutStream, TextEncoding::UTF8);
                    FileOutStream.WriteText(JsonText);
                    TempBlob.CreateInStream(FileInStream, TextEncoding::UTF8);
                    if not DownloadFromStream(FileInStream, ExportFileTitleLbl, '', JsonFileFilterLbl, FileName) then
                        exit;

                    if HasMore then begin
                        Rec."Export Company Line No." := CompanyMapping."Line No.";
                        Rec."Export Next Position" := NextPosition;
                        Rec."Export Batch No." := CurrentBatchNo;
                    end else begin
                        Clear(Rec."Export Company Line No.");
                        Clear(Rec."Export Next Position");
                        Clear(Rec."Export Batch No.");
                    end;
                    Rec.Modify(true);
                    CurrPage.Update(false);

                    if HasMore then
                        Message(ExportBatchCompleteMsg, CurrentBatchNo)
                    else
                        Message(ExportCompleteMsg, CurrentBatchNo);
                end;
            }
            action(ImportJson)
            {
                ApplicationArea = All;
                Caption = 'Import JSON';
                Image = Import;
                ToolTip = 'Import records from a JSON file into the mapped destination company.';

                trigger OnAction()
                var
                    Transfer: Codeunit "DM JSON Transfer";
                    FileInStream: InStream;
                    FileName: Text;
                    ImportedCount: Integer;
                begin
                    CurrPage.Update(true);
                    if Rec."Entry No." = 0 then
                        Error(SaveMappingFirstErr);
                    if not UploadIntoStream(ImportFileTitleLbl, '', JsonFileFilterLbl, FileName, FileInStream) then
                        exit;

                    ImportedCount := Transfer.ImportTableMappingFromStream(
                        FileInStream,
                        Rec."Profile Code",
                        Rec."Entry No.");
                    Message(ImportCompleteMsg, ImportedCount, FileName);
                end;
            }
            action(FieldMappings)
            {
                ApplicationArea = All;
                Caption = 'Field Mappings';
                Image = Setup;
                ToolTip = 'Configure how fields are mapped between the source and destination tables.';

                trigger OnAction()
                var
                    FieldMappingsPage: Page "DM Field Mappings";
                begin
                    CurrPage.Update(true);
                    FieldMappingsPage.SetTableMapping(Rec."Profile Code", Rec."Entry No.");
                    FieldMappingsPage.Run();
                end;
            }
            action(ResetExport)
            {
                ApplicationArea = All;
                Caption = 'Reset Export';
                Image = ClearLog;
                ToolTip = 'Restart the JSON export from the first record.';

                trigger OnAction()
                begin
                    if Rec."Export Company Line No." = 0 then
                        exit;
                    if not Confirm(ResetExportQst) then
                        exit;
                    Clear(Rec."Export Company Line No.");
                    Clear(Rec."Export Next Position");
                    Clear(Rec."Export Batch No.");
                    Rec.Modify(true);
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec."Profile Code" := Rec.GetRangeMin("Profile Code");
    end;

    trigger OnAfterGetRecord()
    var
        AllObjWithCaption: Record AllObjWithCaption;
    begin
        SourceTableName := '';
        if AllObjWithCaption.Get(AllObjWithCaption."Object Type"::Table, Rec."Source Table ID") then
            SourceTableName := GetObjectName(AllObjWithCaption);

        DestinationTableName := '';
        if AllObjWithCaption.Get(AllObjWithCaption."Object Type"::Table, Rec."Destination Table ID") then
            DestinationTableName := GetObjectName(AllObjWithCaption);
    end;

    local procedure GetObjectName(AllObjWithCaption: Record AllObjWithCaption): Text[249]
    begin
        if AllObjWithCaption."Object Caption" <> '' then
            exit(AllObjWithCaption."Object Caption");
        exit(AllObjWithCaption."Object Name");
    end;

    var
        SourceTableName: Text[249];
        DestinationTableName: Text[249];
        SaveMappingFirstErr: Label 'Save the table mapping before exporting or importing data.';
        ExportStateInvalidErr: Label 'The selected company mapping for the ongoing export no longer exists. Reset the export and start again.';
        InvalidExportErr: Label 'The export produced an invalid JSON package.';
        ContinuationTooLongErr: Label 'The export continuation position is too long to save. Reset the export and try a different table.';
        ExportFileTitleLbl: Label 'Export migration data';
        ImportFileTitleLbl: Label 'Select migration data JSON file';
        JsonFileFilterLbl: Label 'JSON files (*.json)|*.json';
        ExportBatchCompleteMsg: Label 'JSON batch %1 was downloaded. Select Export JSON again to download the next batch.';
        ExportCompleteMsg: Label 'JSON export completed in %1 batch(es).';
        ImportCompleteMsg: Label '%1 records were imported from %2.';
        ResetExportQst: Label 'Do you want to restart this export from the first record?';
}
