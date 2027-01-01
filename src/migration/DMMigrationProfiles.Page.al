page 60100 "DM Migration Profiles"
{
    Caption = 'Migration Profiles';
    PageType = List;
    SourceTable = "DM Migration Profile";
    CardPageId = "DM Migration Profile Card";
    UsageCategory = Lists;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(General)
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
        }
    }
}
