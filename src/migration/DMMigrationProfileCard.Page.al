page 60101 "DM Migration Profile Card"
{
    Caption = 'Migration Profile';
    PageType = Card;
    SourceTable = "DM Migration Profile";
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Code; Rec.Code)
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the unique code of the migration profile.';
                }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies what the migration profile is used for.';
                }
                field(Enabled; Rec.Enabled)
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies whether the migration profile can be used.';
                }
            }
            part(CompanyMappings; "DM Company Mappings")
            {
                ApplicationArea = All;
                SubPageLink = "Profile Code" = field(Code);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ValidateDestination)
            {
                ApplicationArea = All;
                Caption = 'Validate Destination Mapping';
                Image = Check;
                ToolTip = 'Check that every configured destination table and field exists in the receiving Business Central environment.';

                trigger OnAction()
                var
                    CompanyMapping: Record "DM Company Mapping";
                    CompanyMappingLookup: Page "DM Company Mapping Lookup";
                    DestinationValidator: Codeunit "DM Destination Validator";
                    TablesChecked: Integer;
                    FieldsChecked: Integer;
                    MissingTables: Integer;
                    MissingFields: Integer;
                    Details: Text;
                begin
                    CurrPage.Update(true);
                    CompanyMappingLookup.SetProfile(Rec.Code);
                    CompanyMappingLookup.LookupMode(true);
                    if CompanyMappingLookup.RunModal() <> Action::LookupOK then
                        exit;
                    CompanyMappingLookup.GetSelectedCompanyMapping(CompanyMapping);

                    DestinationValidator.ValidateProfile(
                        Rec.Code,
                        CompanyMapping."Line No.",
                        TablesChecked,
                        FieldsChecked,
                        MissingTables,
                        MissingFields,
                        Details);
                    if (MissingTables = 0) and (MissingFields = 0) then
                        Message(ValidationSuccessMsg, TablesChecked, FieldsChecked, CompanyMapping."Destination Company Name")
                    else
                        Message(ValidationIssuesMsg, TablesChecked, FieldsChecked, CompanyMapping."Destination Company Name", MissingTables, MissingFields, Details);
                end;
            }
            action(PopulateMappings)
            {
                ApplicationArea = All;
                Caption = 'Populate Mappings from Source';
                Image = Suggest;
                ToolTip = 'Create disabled table mappings and default same-number field mappings for tables that contain data in the selected source company.';

                trigger OnAction()
                var
                    CompanyMapping: Record "DM Company Mapping";
                    CompanyMappingLookup: Page "DM Company Mapping Lookup";
                    MappingGenerator: Codeunit "DM Mapping Generator";
                    TablesCreated: Integer;
                    FieldsCreated: Integer;
                    FieldsSkipped: Integer;
                    EmptyTables: Integer;
                    GlobalTables: Integer;
                    InaccessibleTables: Integer;
                    CustomDestinationTables: Integer;
                    TablesWithoutSupportedFields: Integer;
                begin
                    CurrPage.Update(true);
                    CompanyMappingLookup.SetProfile(Rec.Code);
                    CompanyMappingLookup.LookupMode(true);
                    if CompanyMappingLookup.RunModal() <> Action::LookupOK then
                        exit;
                    CompanyMappingLookup.GetSelectedCompanyMapping(CompanyMapping);

                    if not Confirm(GenerateMappingsQst) then
                        exit;

                    MappingGenerator.PopulateFromSourceCompany(
                        Rec.Code,
                        CompanyMapping."Line No.",
                        TablesCreated,
                        FieldsCreated,
                        FieldsSkipped,
                        EmptyTables,
                        GlobalTables,
                        InaccessibleTables,
                        CustomDestinationTables,
                        TablesWithoutSupportedFields);
                    Message(GenerateMappingsCompleteMsg, TablesCreated, FieldsCreated, FieldsSkipped, EmptyTables, GlobalTables, InaccessibleTables, CustomDestinationTables, TablesWithoutSupportedFields);
                end;
            }
            action(TableMappings)
            {
                ApplicationArea = All;
                Caption = 'Table Mappings';
                Image = Setup;
                RunObject = page "DM Table Mappings";
                RunPageLink = "Profile Code" = field(Code);
                ToolTip = 'Configure table and field mappings for this profile.';
            }
        }
    }

    var
        ValidationSuccessMsg: Label 'Validated %1 tables and %2 fields in destination company %3. All destination tables and fields exist.';
        ValidationIssuesMsg: Label 'Validated %1 tables and %2 fields in destination company %3. Missing tables: %4. Missing fields: %5. First issues: %6';
        GenerateMappingsQst: Label 'Create default mappings for tables with data in the selected source company? New table mappings will be disabled for review.';
        GenerateMappingsCompleteMsg: Label 'Created %1 table mappings and %2 field mappings. Skipped %3 unsupported fields, %4 empty tables, %5 global or temporary tables, %6 inaccessible tables, %7 tables mapped to a different destination table, and %8 tables with no supported fields.';
}
