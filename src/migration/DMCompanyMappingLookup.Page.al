page 60105 "DM Company Mapping Lookup"
{
    Caption = 'Select Company Mapping';
    PageType = List;
    SourceTable = "DM Company Mapping";
    Editable = false;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Source Company Name"; Rec."Source Company Name")
                {
                    ApplicationArea = All;
                }
                field("Destination Company Name"; Rec."Destination Company Name")
                {
                    ApplicationArea = All;
                }
            }
        }
    }

    procedure SetProfile(ProfileCode: Code[20])
    begin
        Rec.SetRange("Profile Code", ProfileCode);
        Rec.SetRange(Enabled, true);
    end;

    procedure GetSelectedCompanyMapping(var CompanyMapping: Record "DM Company Mapping")
    begin
        CompanyMapping := Rec;
    end;
}
