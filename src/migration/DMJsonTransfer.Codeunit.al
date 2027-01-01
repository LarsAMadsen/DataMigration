codeunit 60100 "DM JSON Transfer"
{
    procedure ExportTableMapping(ProfileCode: Code[20]; TableMappingEntryNo: Integer; CompanyMappingLineNo: Integer; StartingPosition: Text): Text
    var
        Profile: Record "DM Migration Profile";
        TableMapping: Record "DM Table Mapping";
        CompanyMapping: Record "DM Company Mapping";
        FieldMapping: Record "DM Field Mapping";
        SourceRecordRef: RecordRef;
        SourceFieldRef: FieldRef;
        Payload: JsonObject;
        Records: JsonArray;
        RecordObject: JsonObject;
        FieldValue: Text;
        FieldKey: Text;
        NextPosition: Text;
        JsonText: Text;
        RecordCount: Integer;
        HasCurrentRecord: Boolean;
    begin
        GetEnabledMappings(ProfileCode, TableMappingEntryNo, CompanyMappingLineNo, Profile, TableMapping, CompanyMapping);

        SourceRecordRef.Open(TableMapping."Source Table ID");
        SourceRecordRef.ChangeCompany(CompanyMapping."Source Company Name");
        FieldMapping.SetRange("Profile Code", ProfileCode);
        FieldMapping.SetRange("Table Mapping Entry No.", TableMappingEntryNo);
        FieldMapping.SetRange(Enabled, true);
        if not FieldMapping.FindFirst() then
            Error(NoEnabledFieldMappingsErr);

        if StartingPosition = '' then
            HasCurrentRecord := SourceRecordRef.FindSet(false)
        else begin
            SourceRecordRef.SetPosition(StartingPosition);
            HasCurrentRecord := SourceRecordRef.Find('=');
            if not HasCurrentRecord then
                Error(InvalidContinuationErr);
        end;

        if HasCurrentRecord then
            repeat
                Clear(RecordObject);
                if FieldMapping.FindSet(false) then
                    repeat
                        SourceFieldRef := SourceRecordRef.Field(FieldMapping."Source Field No.");
                        if SourceFieldRef.Class() <> FieldClass::Normal then
                            Error(UnsupportedFieldClassErr, SourceFieldRef.Number());
                        EnsureSupportedFieldType(SourceFieldRef.Type());
                        FieldValue := Format(SourceFieldRef.Value, 0, 9);
                        FieldKey := Format(FieldMapping."Source Field No.", 0, 9);
                        if not RecordObject.Contains(FieldKey) then
                            RecordObject.Add(FieldKey, FieldValue);
                    until FieldMapping.Next() = 0;

                Records.Add(RecordObject);
                RecordCount += 1;
                HasCurrentRecord := SourceRecordRef.Next() <> 0;
                if HasCurrentRecord and (RecordCount >= 500) then
                    NextPosition := SourceRecordRef.GetPosition();
            until not HasCurrentRecord or (RecordCount >= 500);

        Payload.Add('schemaVersion', 1);
        Payload.Add('profileCode', ProfileCode);
        Payload.Add('tableMappingEntryNo', TableMappingEntryNo);
        Payload.Add('companyMappingLineNo', CompanyMappingLineNo);
        Payload.Add('sourceTableId', TableMapping."Source Table ID");
        Payload.Add('destinationTableId', TableMapping."Destination Table ID");
        Payload.Add('sourceCompany', CompanyMapping."Source Company Name");
        Payload.Add('destinationCompany', CompanyMapping."Destination Company Name");
        Payload.Add('hasMore', HasCurrentRecord);
        Payload.Add('nextPosition', NextPosition);
        Payload.Add('records', Records);
        Payload.WriteTo(JsonText);
        exit(JsonText);
    end;

    procedure ImportTableMapping(JsonText: Text; ExpectedProfileCode: Code[20]; ExpectedTableMappingEntryNo: Integer): Integer
    var
        Payload: JsonObject;
    begin
        if not Payload.ReadFrom(JsonText) then
            Error(InvalidJsonErr);

        exit(ImportPayload(Payload, ExpectedProfileCode, ExpectedTableMappingEntryNo));
    end;

    procedure ImportTableMappingFromStream(JsonInStream: InStream; ExpectedProfileCode: Code[20]; ExpectedTableMappingEntryNo: Integer): Integer
    var
        Payload: JsonObject;
    begin
        if not Payload.ReadFrom(JsonInStream) then
            Error(InvalidJsonErr);

        exit(ImportPayload(Payload, ExpectedProfileCode, ExpectedTableMappingEntryNo));
    end;

    local procedure ImportPayload(Payload: JsonObject; ExpectedProfileCode: Code[20]; ExpectedTableMappingEntryNo: Integer): Integer
    var
        Profile: Record "DM Migration Profile";
        TableMapping: Record "DM Table Mapping";
        CompanyMapping: Record "DM Company Mapping";
        FieldMapping: Record "DM Field Mapping";
        DestinationRecordRef: RecordRef;
        DestinationFieldRef: FieldRef;
        Records: JsonArray;
        RecordToken: JsonToken;
        RecordObject: JsonObject;
        FieldToken: JsonToken;
        ValueToken: JsonToken;
        ValueText: Text;
        ProfileCode: Code[20];
        TableMappingEntryNo: Integer;
        SourceTableMappingEntryNo: Integer;
        CompanyMappingLineNo: Integer;
        SourceCompanyName: Text;
        DestinationCompanyName: Text;
        RecordIndex: Integer;
        ImportedCount: Integer;
    begin
        if GetIntegerProperty(Payload, 'schemaVersion') <> 1 then
            Error(UnsupportedSchemaVersionErr);

        ProfileCode := CopyStr(GetTextProperty(Payload, 'profileCode'), 1, MaxStrLen(ProfileCode));
        SourceTableMappingEntryNo := GetIntegerProperty(Payload, 'tableMappingEntryNo');
        if (ProfileCode <> ExpectedProfileCode) or (SourceTableMappingEntryNo < 1) then
            Error(ImportMappingMismatchErr);
        TableMappingEntryNo := ExpectedTableMappingEntryNo;
        SourceCompanyName := GetTextProperty(Payload, 'sourceCompany');
        DestinationCompanyName := GetTextProperty(Payload, 'destinationCompany');
        GetCompanyMappingByNames(ProfileCode, SourceCompanyName, DestinationCompanyName, CompanyMapping);
        CompanyMappingLineNo := CompanyMapping."Line No.";
        GetEnabledMappings(ProfileCode, TableMappingEntryNo, CompanyMappingLineNo, Profile, TableMapping, CompanyMapping);

        if GetIntegerProperty(Payload, 'sourceTableId') <> TableMapping."Source Table ID" then
            Error(TableMappingMismatchErr);
        if GetIntegerProperty(Payload, 'destinationTableId') <> TableMapping."Destination Table ID" then
            Error(TableMappingMismatchErr);

        if not Payload.Get('records', FieldToken) then
            Error(InvalidJsonErr);
        Records := FieldToken.AsArray();
        if Records.Count() > 500 then
            Error(TooManyRecordsErr, 500);

        FieldMapping.SetRange("Profile Code", ProfileCode);
        FieldMapping.SetRange("Table Mapping Entry No.", TableMappingEntryNo);
        FieldMapping.SetRange(Enabled, true);
        if not FieldMapping.FindFirst() then
            Error(NoEnabledFieldMappingsErr);

        DestinationRecordRef.Open(TableMapping."Destination Table ID");
        DestinationRecordRef.ChangeCompany(CompanyMapping."Destination Company Name");

        for RecordIndex := 0 to Records.Count() - 1 do begin
            Records.Get(RecordIndex, RecordToken);
            RecordObject := RecordToken.AsObject();
            DestinationRecordRef.Init();

            if FieldMapping.FindSet(false) then
                repeat
                    if not RecordObject.Get(Format(FieldMapping."Source Field No.", 0, 9), ValueToken) then
                        Error(MissingMappedFieldErr, FieldMapping."Source Field No.");

                    ValueText := ValueToken.AsValue().AsText();
                    DestinationFieldRef := DestinationRecordRef.Field(FieldMapping."Destination Field No.");
                    if DestinationFieldRef.Class() <> FieldClass::Normal then
                        Error(UnsupportedFieldClassErr, DestinationFieldRef.Number());
                    ValidateFieldValue(DestinationFieldRef, ValueText);
                until FieldMapping.Next() = 0;

            if not DestinationRecordRef.Insert(true) then
                Error(InsertFailedErr);
            ImportedCount += 1;
        end;

        exit(ImportedCount);
    end;

    local procedure GetEnabledMappings(ProfileCode: Code[20]; TableMappingEntryNo: Integer; CompanyMappingLineNo: Integer; var Profile: Record "DM Migration Profile"; var TableMapping: Record "DM Table Mapping"; var CompanyMapping: Record "DM Company Mapping")
    begin
        if not Profile.Get(ProfileCode) then
            Error(ProfileNotFoundErr, ProfileCode);
        if not Profile.Enabled then
            Error(ProfileDisabledErr, ProfileCode);

        if not TableMapping.Get(ProfileCode, TableMappingEntryNo) then
            Error(TableMappingNotFoundErr, TableMappingEntryNo);
        if not TableMapping.Enabled then
            Error(TableMappingDisabledErr, TableMappingEntryNo);

        if not CompanyMapping.Get(ProfileCode, CompanyMappingLineNo) then
            Error(CompanyMappingNotFoundErr, CompanyMappingLineNo);
        if not CompanyMapping.Enabled then
            Error(CompanyMappingDisabledErr, CompanyMappingLineNo);
    end;

    local procedure GetCompanyMappingByNames(ProfileCode: Code[20]; SourceCompanyName: Text; DestinationCompanyName: Text; var CompanyMapping: Record "DM Company Mapping")
    var
        CompanyMappingLineNo: Integer;
    begin
        CompanyMapping.SetRange("Profile Code", ProfileCode);
        CompanyMapping.SetRange("Source Company Name", SourceCompanyName);
        CompanyMapping.SetRange("Destination Company Name", DestinationCompanyName);
        CompanyMapping.SetRange(Enabled, true);
        if not CompanyMapping.FindFirst() then
            Error(CompanyMappingNotFoundByNameErr);

        CompanyMappingLineNo := CompanyMapping."Line No.";
        if CompanyMapping.Next() <> 0 then
            Error(AmbiguousCompanyMappingErr);
        CompanyMapping.Get(ProfileCode, CompanyMappingLineNo);
    end;

    local procedure GetTextProperty(JsonObjectValue: JsonObject; PropertyName: Text): Text
    var
        JsonTokenValue: JsonToken;
    begin
        if not JsonObjectValue.Get(PropertyName, JsonTokenValue) then
            Error(MissingJsonPropertyErr, PropertyName);
        exit(JsonTokenValue.AsValue().AsText());
    end;

    local procedure GetIntegerProperty(JsonObjectValue: JsonObject; PropertyName: Text): Integer
    var
        IntegerValue: Integer;
        JsonTokenValue: JsonToken;
    begin
        if not JsonObjectValue.Get(PropertyName, JsonTokenValue) then
            Error(MissingJsonPropertyErr, PropertyName);
        if not Evaluate(IntegerValue, JsonTokenValue.AsValue().AsText(), 9) then
            Error(InvalidJsonPropertyErr, PropertyName);
        exit(IntegerValue);
    end;

    local procedure EnsureSupportedFieldType(FieldTypeValue: FieldType)
    begin
        case FieldTypeValue of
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
                exit;
            else
                Error(UnsupportedFieldTypeErr, Format(FieldTypeValue));
        end;
    end;

    local procedure ValidateFieldValue(var DestinationFieldRef: FieldRef; ValueText: Text)
    var
        BigIntegerValue: BigInteger;
        BooleanValue: Boolean;
        DateValue: Date;
        DateTimeValue: DateTime;
        DecimalValue: Decimal;
        GuidValue: Guid;
        IntegerValue: Integer;
        TimeValue: Time;
    begin
        case DestinationFieldRef.Type() of
            FieldType::Text,
            FieldType::Code,
            FieldType::Option:
                DestinationFieldRef.Validate(ValueText);
            FieldType::Integer:
                begin
                    if not Evaluate(IntegerValue, ValueText, 9) then
                        Error(InvalidFieldValueErr, DestinationFieldRef.Number());
                    DestinationFieldRef.Validate(IntegerValue);
                end;
            FieldType::BigInteger:
                begin
                    if not Evaluate(BigIntegerValue, ValueText, 9) then
                        Error(InvalidFieldValueErr, DestinationFieldRef.Number());
                    DestinationFieldRef.Validate(BigIntegerValue);
                end;
            FieldType::Decimal:
                begin
                    if not Evaluate(DecimalValue, ValueText, 9) then
                        Error(InvalidFieldValueErr, DestinationFieldRef.Number());
                    DestinationFieldRef.Validate(DecimalValue);
                end;
            FieldType::Boolean:
                begin
                    if not Evaluate(BooleanValue, ValueText, 9) then
                        Error(InvalidFieldValueErr, DestinationFieldRef.Number());
                    DestinationFieldRef.Validate(BooleanValue);
                end;
            FieldType::Date:
                begin
                    if ValueText = '' then
                        Clear(DateValue)
                    else
                        if not Evaluate(DateValue, ValueText, 9) then
                            Error(InvalidFieldValueErr, DestinationFieldRef.Number());
                    DestinationFieldRef.Validate(DateValue);
                end;
            FieldType::Time:
                begin
                    if ValueText = '' then
                        Clear(TimeValue)
                    else
                        if not Evaluate(TimeValue, ValueText, 9) then
                            Error(InvalidFieldValueErr, DestinationFieldRef.Number());
                    DestinationFieldRef.Validate(TimeValue);
                end;
            FieldType::DateTime:
                begin
                    if ValueText = '' then
                        Clear(DateTimeValue)
                    else
                        if not Evaluate(DateTimeValue, ValueText, 9) then
                            Error(InvalidFieldValueErr, DestinationFieldRef.Number());
                    DestinationFieldRef.Validate(DateTimeValue);
                end;
            FieldType::Guid:
                begin
                    if ValueText = '' then
                        Clear(GuidValue)
                    else
                        if not Evaluate(GuidValue, ValueText, 9) then
                            Error(InvalidFieldValueErr, DestinationFieldRef.Number());
                    DestinationFieldRef.Validate(GuidValue);
                end;
            else
                Error(UnsupportedFieldTypeErr, Format(DestinationFieldRef.Type()));
        end;
    end;

    var
        InvalidJsonErr: Label 'The JSON package is invalid or incomplete.';
        UnsupportedSchemaVersionErr: Label 'The JSON package uses an unsupported schema version.';
        TableMappingMismatchErr: Label 'The table IDs in the JSON package do not match the configured table mapping.';
        MissingMappedFieldErr: Label 'The JSON package is missing the configured source field %1.';
        InsertFailedErr: Label 'The destination record could not be inserted.';
        ProfileNotFoundErr: Label 'Migration profile %1 does not exist.';
        ProfileDisabledErr: Label 'Migration profile %1 is disabled.';
        TableMappingNotFoundErr: Label 'Table mapping %1 does not exist.';
        TableMappingDisabledErr: Label 'Table mapping %1 is disabled.';
        CompanyMappingNotFoundErr: Label 'Company mapping %1 does not exist.';
        CompanyMappingDisabledErr: Label 'Company mapping %1 is disabled.';
        CompanyMappingNotFoundByNameErr: Label 'No enabled company mapping matches the company names in the JSON file.';
        AmbiguousCompanyMappingErr: Label 'More than one enabled company mapping matches the company names in the JSON file.';
        MissingJsonPropertyErr: Label 'The JSON package is missing property %1.';
        InvalidJsonPropertyErr: Label 'The JSON property %1 has an invalid value.';
        InvalidFieldValueErr: Label 'The value for destination field %1 is invalid.';
        UnsupportedFieldTypeErr: Label 'Field type %1 is not supported by the JSON transfer.';
        UnsupportedFieldClassErr: Label 'Field %1 is not a normal data field and cannot be transferred.';
        ImportMappingMismatchErr: Label 'The JSON file does not match the selected profile and table mapping.';
        NoEnabledFieldMappingsErr: Label 'The table mapping has no enabled field mappings.';
        TooManyRecordsErr: Label 'The JSON package cannot contain more than %1 records.';
        InvalidContinuationErr: Label 'The continuation position no longer identifies a source record. Restart the export.';
}
