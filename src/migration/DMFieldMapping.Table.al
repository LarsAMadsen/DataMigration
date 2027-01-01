table 60102 "DM Field Mapping"
{
    Caption = 'Field Mapping';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Profile Code"; Code[20])
        {
            Caption = 'Profile Code';
            TableRelation = "DM Migration Profile".Code;
        }
        field(2; "Table Mapping Entry No."; Integer)
        {
            Caption = 'Table Mapping Entry No.';
            TableRelation = "DM Table Mapping"."Entry No." where("Profile Code" = field("Profile Code"));
        }
        field(3; "Line No."; Integer)
        {
            Caption = 'Line No.';
            AutoIncrement = true;
        }
        field(4; "Source Field No."; Integer)
        {
            Caption = 'Source Field No.';
            MinValue = 1;
        }
        field(5; "Destination Field No."; Integer)
        {
            Caption = 'Destination Field No.';
            MinValue = 1;
        }
        field(6; Enabled; Boolean)
        {
            Caption = 'Enabled';
            InitValue = true;
        }
    }

    keys
    {
        key(PK; "Profile Code", "Table Mapping Entry No.", "Line No.")
        {
            Clustered = true;
        }
    }
}
