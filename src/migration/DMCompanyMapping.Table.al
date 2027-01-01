table 60103 "DM Company Mapping"
{
    Caption = 'Company Mapping';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Profile Code"; Code[20])
        {
            Caption = 'Profile Code';
            TableRelation = "DM Migration Profile".Code;
        }
        field(2; "Line No."; Integer)
        {
            Caption = 'Line No.';
            AutoIncrement = true;
        }
        field(3; "Source Company Name"; Text[30])
        {
            Caption = 'Source Company Name';
            NotBlank = true;
        }
        field(4; "Destination Company Name"; Text[30])
        {
            Caption = 'Destination Company Name';
            NotBlank = true;
        }
        field(5; Enabled; Boolean)
        {
            Caption = 'Enabled';
            InitValue = true;
        }
    }

    keys
    {
        key(PK; "Profile Code", "Line No.")
        {
            Clustered = true;
        }
    }
}
