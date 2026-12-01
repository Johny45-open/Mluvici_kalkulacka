using System;
using System.IO;
using System.Text;

class Program {
    static int CountLines(string s) {
        return (s.Count(ch => ch == '\n')) + 1;
    }
    
    static void Main(string[] args) {
        string file = "C:\\Honza\\Projekty_Android \\Mluvici_kalkulacka\\lib/dialogs/reading_order_dialog.dart";
        
<
