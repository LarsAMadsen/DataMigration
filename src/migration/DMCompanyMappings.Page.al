page 60104 "DM Company Mappings"
{
    Caption = 'Company Mappings';
    PageType = ListPart;
    SourceTable = "DM Company Mapping";
    UsageCategory = None;
    ApplicationArea = All;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Source Company Name"; Rec."Source Company Name")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the company to read from in the source tenant.';
                }
                field("Destination Company Name"; Rec."Destination Company Name")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the company to write to in the destination tenant.';
                }
                field(Enabled; Rec.Enabled)
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies whether this company mapping is included.';
                }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec."Profile Code" := Rec.GetRangeMin("Profile Code");
    end;
}
