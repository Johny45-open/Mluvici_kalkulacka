using System;
using System.IO;
using System.Text;
using System.Linq;

class Program {
    static void Main(string[] args) {
        string file = @"C:\Honza\Projekty_Android\Mluvici_kalkulacka\lib/dialogs/reading_order_dialog.dart";
        string content = File.ReadAllText(file, Encoding.UTF8);
        
        // Find the SECOND occurrence of "'Posunout $label výře'" 
        // (first is in section list which was already fixed, second is in items)
        int firstPos = content.IndexOf("'Posunout $label výře'");
        Console.WriteLine($"First 'Posunout $label výře' at: {firstPos}");
        
        if (firstPos < 0) {
            // Try with actual content from the file - use partial match
            firstPos = content.IndexOf("'Move \$label up'");
            Console.WriteLine($"First 'Move \$label up' at: {firstPos}");
            
            // Find SECOND occurrence
            if (firstPos >= 0) {
                int secondPos = content.IndexOf("'Posunout $label výře'"), firstPos + 1);
                Console.WriteLine($"Second 'Posunout $label výře' at: {secondPos}");
                
                if (secondPos > 0) {
                    // Go back to find the start of "Semantics(" in this block
                    int startPos = secondPos;
                    