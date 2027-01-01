codeunit 60101 "DM Mapping Generator"
{
    procedure PopulateFromSourceCompany(ProfileCode: Code[20]; CompanyMappingLineNo: Integer; var TablesCreated: Integer; var FieldsCreated: Integer; var FieldsSkipped: Integer; var EmptyTables: Integer; var GlobalTables: Integer; var InaccessibleTables: Integer; var CustomDestinationTables: Integer; var TablesWithoutSupportedFields: Integer)
    var
        Profile: Record "DM Migration Profile";
        CompanyMapping: Record "DM Company Mapping";
        TableMapping: Record "DM Table Mapping";
        FieldMapping: Record "DM Field Mapping";
        AllObjWithCaption: Record AllObjWithCaption;
        TableMetadata: Record "Table Metadata";
        SourceRecordRef: RecordRef;
        SourceFieldRef: FieldRef;
        CurrentAppId: Guid;
        TableId: Integer;
        FieldIndex: Integer;
        FieldCount: Integer;
        ExistingTableMapping: Boolean;
        TableMappingCreated: Boolean;
        CustomDestinationCounted: Boolean;
        TableHasMappableField: Boolean;
    begin
        if not Profile.Get(ProfileCode) then
            Error(ProfileNotFoundErr, ProfileCode);
        if not Profile.Enabled then
            Error(ProfileDisabledErr, ProfileCode);
        if not CompanyMapping.Get(ProfileCode, CompanyMappingLineNo) then
            Error(CompanyMappingNotFoundErr, CompanyMappingLineNo);
        if not CompanyMapping.Enabled then
            Error(CompanyMappingDisabledErr, CompanyMappingLineNo);

        Evaluate(CurrentAppId, '23492ff2-553d-4f5a-982e-b21a98e3f4a0');
        AllObjWithCaption.SetRange("Object Type", AllObjWithCaption."Object Type"::Table);
        AllObjWithCaption.SetFilter("Object ID", '<%1', 2000000000);
        AllObjWithCaption.SetFilter("App ID", '<>%1', CurrentAppId);
        if AllObjWithCaption.FindSet(false) then
            repeat
                TableId := AllObjWithCaption."Object ID";
                if TableMetadata.Get(TableId) then
                    if TableMetadata.DataPerCompany and (TableMetadata.TableType = TableMetadata.TableType::Normal) then begin
                        SourceRecordRef.Open(TableId);
                        SourceRecordRef.ChangeCompany(CompanyMapping."Source Company Name");
                        if not SourceRecordRef.ReadPermission() then
                            InaccessibleTables += 1
                        else
                            if SourceRecordRef.IsEmpty() then
                                EmptyTables += 1
                            else begin
                                ExistingTableMapping := FindTableMapping(ProfileCode, TableId, TableMapping);
                                TableMappingCreated := false;
                                CustomDestinationCounted := false;
                                TableHasMappableField := false;
                                FieldCount := SourceRecordRef.FieldCount();

                                for FieldIndex := 1 to FieldCount do begin
                                    SourceFieldRef := SourceRecordRef.FieldIndex(FieldIndex);
                                    if IsMappableField(SourceFieldRef) then begin
                                        TableHasMappableField := true;
                                        if not ExistingTableMapping and not TableMappingCreated then begin
                                            CreateTableMapping(ProfileCode, TableId, TableMapping);
                                            TablesCreated += 1;
                                            TableMappingCreated := true;
                                        end;

                                        if ExistingTableMapping and (TableMapping."Destination Table ID" <> TableId) then begin
                                            if not CustomDestinationCounted then begin
                                                CustomDestinationTables += 1;
                                                CustomDestinationCounted := true;
                                            end;
                                        end else
                                            if not FieldMappingExists(ProfileCode, TableMapping."Entry No.", SourceFieldRef.Number()) then begin
                                                CreateFieldMapping(ProfileCode, TableMapping."Entry No.", SourceFieldRef.Number());
                                                FieldsCreated += 1;
                                            end;
                                    end else
                                        FieldsSkipped += 1;
                                end;
                                if not TableHasMappableField then
                                    TablesWithoutSupportedFields += 1;
                            end;
                        SourceRecordRef.Close();
                    end else
                        GlobalTables += 1;
            until AllObjWithCaption.Next() = 0;
    end;

    local procedure FindTableMapping(ProfileCode: Code[20]; SourceTableId: Integer; var TableMapping: Record "DM Table Mapping"): Boolean
    var
        EntryNo: Integer;
    begin
        TableMapping.SetRange("Profile Code", ProfileCode);
        TableMapping.SetRange("Source Table ID", SourceTableId);
        if not TableMapping.FindFirst() then
            exit(false);

        EntryNo := TableMapping."Entry No.";
        if TableMapping.Next() <> 0 then
            Error(MultipleTableMappingsErr, SourceTableId);
        TableMapping.Get(ProfileCode, EntryNo);
        exit(true);
    end;

    local procedure FieldMappingExists(ProfileCode: Code[20]; TableMappingEntryNo: Integer; SourceFieldNo: Integer): Boolean
    var
        FieldMapping: Record "DM Field Mapping";
    begin
        FieldMapping.SetRange("Profile Code", ProfileCode);
        FieldMapping.SetRange("Table Mapping Entry No.", TableMappingEntryNo);
        FieldMapping.SetRange("Source Field No.", SourceFieldNo);
        exit(FieldMapping.FindFirst());
    end;

    local procedure CreateTableMapping(ProfileCode: Code[20]; TableId: Integer; var TableMapping: Record "DM Table Mapping")
    begin
        TableMapping.Reset();
        TableMapping.Init();
        TableMapping."Profile Code" := ProfileCode;
        TableMapping."Source Table ID" := TableId;
        TableMapping."Destination Table ID" := TableId;
        TableMapping.Enabled := false;
        TableMapping.Insert(true);
    end;

    local procedure CreateFieldMapping(ProfileCode: Code[20]; TableMappingEntryNo: Integer; FieldNo: Integer)
    var
        FieldMapping: Record "DM Field Mapping";
    begin
        FieldMapping.Init();
        FieldMapping."Profile Code" := ProfileCode;
        FieldMapping."Table Mapping Entry No." := TableMappingEntryNo;
        FieldMapping."Source Field No." := FieldNo;
        FieldMapping."Destination Field No." := FieldNo;
        FieldMapping.Enabled := true;
        FieldMapping.Insert(true);
    end;

    local procedure IsMappableField(SourceFieldRef: FieldRef): Boolean
    begin
        if SourceFieldRef.Class() <> FieldClass::Normal then
            exit(false);

        case SourceFieldRef.Type() of
            FieldType::Text,
            FieldType::Code,
            FieldType::Integer,
            FieldType::BigInteger,
            FieldType::Decimal,
            FieldType::Boolean,
            FieldType::Date,
            FieldType::Time,
            FieldType::DateTime,
            FieldType::Guid,
            FieldType::Option:
                exit(true);
            else
                exit(false);
        end;
    end;

    var
        ProfileNotFoundErr: Label 'Migration profile %1 does not exist.';
        ProfileDisabledErr: Label 'Migration profile %1 is disabled.';
        CompanyMappingNotFoundErr: Label 'Company mapping %1 does not exist.';
        CompanyMappingDisabledErr: Label 'Company mapping %1 is disabled.';
        MultipleTableMappingsErr: Label 'More than one table mapping exists for source table %1. Resolve the duplicate before generating mappings.';
}
