table 60101 "DM Table Mapping"
{
    Caption = 'Table Mapping';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Profile Code"; Code[20])
        {
            Caption = 'Profile Code';
            TableRelation = "DM Migration Profile".Code;
        }
        field(2; "Entry No."; Integer)
        {
            Caption = 'Entry No.';
            AutoIncrement = true;
        }
        field(3; "Source Table ID"; Integer)
        {
            Caption = 'Source Table ID';
            MinValue = 1;
        }
        field(4; "Destination Table ID"; Integer)
        {
            Caption = 'Destination Table ID';
            MinValue = 1;
        }
        field(5; Enabled; Boolean)
        {
            Caption = 'Enabled';
            InitValue = true;
        }
        field(6; "Export Company Line No."; Integer)
        {
            Caption = 'Export Company Line No.';
            DataClassification = SystemMetadata;
        }
        field(7; "Export Next Position"; Text[2048])
        {
            Caption = 'Export Next Position';
            DataClassification = SystemMetadata;
        }
        field(8; "Export Batch No."; Integer)
        {
            Caption = 'Export Batch No.';
            DataClassification = SystemMetadata;
        }
    }

    keys
    {
        key(PK; "Profile Code", "Entry No.")
        {
            Clustered = true;
        }
    }
}
