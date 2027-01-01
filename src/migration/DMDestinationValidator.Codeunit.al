codeunit 60102 "DM Destination Validator"
{
    procedure ValidateProfile(ProfileCode: Code[20]; CompanyMappingLineNo: Integer; var TablesChecked: Integer; var FieldsChecked: Integer; var MissingTables: Integer; var MissingFields: Integer; var Details: Text)
    var
        Profile: Record "DM Migration Profile";
        CompanyMapping: Record "DM Company Mapping";
        Company: Record Company;
        TableMapping: Record "DM Table Mapping";
        FieldMapping: Record "DM Field Mapping";
        TableMetadata: Record "Table Metadata";
        FieldMetadata: Record Field;
        DetailCount: Integer;
    begin
        if not Profile.Get(ProfileCode) then
            Error(ProfileNotFoundErr, ProfileCode);
        if not CompanyMapping.Get(ProfileCode, CompanyMappingLineNo) then
            Error(CompanyMappingNotFoundErr, CompanyMappingLineNo);
        if not CompanyMapping.Enabled then
            Error(CompanyMappingDisabledErr, CompanyMappingLineNo);
        if not Company.Get(CompanyMapping."Destination Company Name") then
            Error(DestinationCompanyNotFoundErr, CompanyMapping."Destination Company Name");

        TableMapping.SetRange("Profile Code", ProfileCode);
        if TableMapping.FindSet(false) then
            repeat
                TablesChecked += 1;
                if not TableMetadata.Get(TableMapping."Destination Table ID") then begin
                    MissingTables += 1;
                    AddDetail(Details, DetailCount, StrSubstNo(MissingTableDetailLbl, TableMapping."Destination Table ID"));
                end else begin
                    FieldMapping.SetRange("Profile Code", ProfileCode);
                    FieldMapping.SetRange("Table Mapping Entry No.", TableMapping."Entry No.");
                    if FieldMapping.FindSet(false) then
                        repeat
                            FieldsChecked += 1;
                            FieldMetadata.SetRange(TableNo, TableMapping."Destination Table ID");
                            FieldMetadata.SetRange("No.", FieldMapping."Destination Field No.");
                            if not FieldMetadata.FindFirst() then begin
                                MissingFields += 1;
                                AddDetail(Details, DetailCount, StrSubstNo(MissingFieldDetailLbl, TableMapping."Destination Table ID", FieldMapping."Destination Field No."));
                            end;
                        until FieldMapping.Next() = 0;
                end;
            until TableMapping.Next() = 0;
    end;

    local procedure AddDetail(var Details: Text; var DetailCount: Integer; Issue: Text)
    begin
        if DetailCount < 10 then begin
            if Details <> '' then
                Details += ' | ';
            Details += Issue;
        end else
            if DetailCount = 10 then
                Details += ' | ...';
        DetailCount += 1;
    end;

    var
        ProfileNotFoundErr: Label 'Migration profile %1 does not exist.';
        CompanyMappingNotFoundErr: Label 'Company mapping %1 does not exist.';
        CompanyMappingDisabledErr: Label 'Company mapping %1 is disabled.';
        DestinationCompanyNotFoundErr: Label 'Destination company %1 is not present in this Business Central environment. Run the validator in the receiving tenant.';
        MissingTableDetailLbl: Label 'Destination table %1 is missing.';
        MissingFieldDetailLbl: Label 'Table %1, destination field %2 is missing.';
}
