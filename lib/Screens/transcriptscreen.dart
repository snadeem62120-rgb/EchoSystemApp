import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:flutter/services.dart';
import '../app_settings.dart';

// STEP 1: Purana import hatayein aur naya database helper import karein
// import 'MainScreen.dart'; // YEH LINE DELETE KAR DEIN
import '../database_helper.dart'; // YEH LINE ADD KAREIN

// STEP 2: StatelessWidget ko StatefulWidget mein badlein taake data load kar sakein
class TranscriptScreen extends StatefulWidget {
  final bool isPremium;

  const TranscriptScreen({super.key, this.isPremium = false});

  @override
  State<TranscriptScreen> createState() => _TranscriptScreenState();
}

class _TranscriptScreenState extends State<TranscriptScreen> {
  // STEP 3: Data store karne ke liye State variables banayein
  List<Conversation> _conversations = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTranscripts();
  }

  // STEP 4: Database se data load karne ke liye naya function
  Future<void> _loadTranscripts() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    
    final dbHelper = DatabaseHelper();
    final conversationsFromDb = await dbHelper.getConversations(isPremium: widget.isPremium);
    
    if (mounted) {
      setState(() {
        // Database se data aane ke baad reverse karne ki zaroorat nahi
        // Kyunke query mein 'ORDER BY DESC' pehle se hai.
        _conversations = conversationsFromDb;
        _isLoading = false;
      });
    }
  }

  // AAPKA ORIGINAL 'generatePDF' FUNCTION, AB '_conversations' USE KAR RAHA HAI
  Future<void> generatePDF(BuildContext context) async {
    if (_conversations.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No conversations to export. Record some conversations first.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final pdf = pw.Document();
    pw.Font? urduFont;
    try {
      urduFont = pw.Font.ttf(await rootBundle.load('assets/fonts/NotoNastaliqUrdu-Regular.ttf'));
    } catch (e) {
      urduFont = null;
      print("Could not load Urdu font: $e");
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(20),
        build: (pw.Context context) {
          return [
            pw.Header(
              level: 0,
              child: pw.Text(
                'Echo See - Conversation Transcripts',
                style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
              ),
            ),
            pw.SizedBox(height: 20),
            ..._conversations.map((conversation) {
              final isUrdu = conversation.language == 'Urdu';
              return pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Container(
                    padding: const pw.EdgeInsets.all(10),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: PdfColors.grey),
                      borderRadius: pw.BorderRadius.circular(5),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('Language: ${conversation.language}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                        pw.Text('Recorded: ${_formatDateTime(conversation.timestamp)}', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                        pw.SizedBox(height: 10),
                        pw.Text('Original Text:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                        pw.Text(conversation.text, style: pw.TextStyle(font: isUrdu ? urduFont : null)),
                        if (conversation.translatedText != null && conversation.translatedText!.isNotEmpty) ...[
                          pw.SizedBox(height: 10),
                          pw.Text('Translation:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                          pw.Text(conversation.translatedText!, style: pw.TextStyle(font: !isUrdu ? urduFont : null)),
                        ],
                      ],
                    ),
                  ),
                  pw.SizedBox(height: 15),
                ],
              );
            }).toList(),
          ];
        },
      ),
    );

    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdf.save());
  }
  
  // AAPKA ORIGINAL '_exportPDF' FUNCTION
  void _exportPDF(BuildContext context) async {
    try {
      await generatePDF(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error generating PDF: $e'), backgroundColor: Colors.red),
      );
    }
  }

  // AAPKA ORIGINAL '_clearAll' FUNCTION, AB DATABASE SE DELETE KAREGA
  void _clearAll(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.grey[900],
          title: const Text('Clear All Conversations', style: TextStyle(color: Colors.white)),
          content: const Text('Are you sure you want to delete all conversations? This action cannot be undone.', style: TextStyle(color: Colors.white70)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () async {
                final dbHelper = DatabaseHelper();
                await dbHelper.clearAllConversations();
                Navigator.pop(context);
                await _loadTranscripts(); // UI ko refresh karein
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('All conversations deleted'), backgroundColor: Colors.green),
                  );
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Delete All', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }
  
  // AAPKE ORIGINAL HELPER FUNCTIONS, BILKUL WAISE HI
  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _exportSingleConversationPDF(BuildContext context, Conversation conversation, int index) async {
    // YEH AAPKA POORA ORIGINAL FUNCTION HAI, BINA KISI TABDEELI KE
    try {
      final pdf = pw.Document();
      pw.Font? urduFont;
      try {
        urduFont = pw.Font.ttf(await rootBundle.load('assets/fonts/NotoNastaliqUrdu-Regular.ttf'));
      } catch (e) { urduFont = null; }

      final isUrdu = conversation.language == 'Urdu';
      final formattedDateTime = _formatDateTime(conversation.timestamp);

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(20),
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(16),
                  decoration: pw.BoxDecoration(color: PdfColors.grey200, borderRadius: pw.BorderRadius.circular(8)),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('Echo See - Conversation Export', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: PdfColors.black)),
                      pw.SizedBox(height: 8),
                      pw.Text('Conversation #${_conversations.length - index}', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: PdfColors.blue)),
                      pw.SizedBox(height: 4),
                      pw.Text('Language: ${conversation.language}', style: const pw.TextStyle(fontSize: 14, color: PdfColors.grey700)),
                      pw.Text('Recorded: $formattedDateTime', style: const pw.TextStyle(fontSize: 14, color: PdfColors.grey700)),
                    ],
                  ),
                ),
                pw.SizedBox(height: 20),
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(16),
                  decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey400), borderRadius: pw.BorderRadius.circular(8)),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('Original Text (${conversation.language}):', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: isUrdu ? PdfColors.green : PdfColors.blue)),
                      pw.SizedBox(height: 8),
                      pw.Text(conversation.text, style: pw.TextStyle(fontSize: 14, font: isUrdu ? urduFont : null), textDirection: isUrdu ? pw.TextDirection.rtl : pw.TextDirection.ltr),
                    ],
                  ),
                ),
                if (conversation.translatedText != null && conversation.translatedText!.isNotEmpty) ...[
                  pw.SizedBox(height: 16),
                  pw.Container(
                    width: double.infinity,
                    padding: const pw.EdgeInsets.all(16),
                    decoration: pw.BoxDecoration(color: PdfColors.blue50, border: pw.Border.all(color: PdfColors.blue), borderRadius: pw.BorderRadius.circular(8)),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('Translation (${isUrdu ? "English" : "Urdu"}):', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: PdfColors.blue)),
                        pw.SizedBox(height: 8),
                        pw.Text(conversation.translatedText!, style: pw.TextStyle(fontSize: 14, font: !isUrdu ? urduFont : null), textDirection: !isUrdu ? pw.TextDirection.rtl : pw.TextDirection.ltr),
                      ],
                    ),
                  ),
                ],
                pw.Spacer(),
                pw.Divider(),
                pw.Text('Generated by Echo See Smart Glasses App', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
                pw.Text('Export Date: ${_formatDateTime(DateTime.now())}', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
              ],
            );
          },
        ),
      );
      await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdf.save(), name: 'EchoSee_Conversation_${_conversations.length - index}_${DateTime.now().millisecondsSinceEpoch}');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('PDF exported successfully for Conversation #${_conversations.length - index}'), backgroundColor: Colors.green, duration: const Duration(seconds: 2)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error exporting PDF: $e'), backgroundColor: Colors.red, duration: const Duration(seconds: 3)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final isTablet = screenSize.width > 600;
    final AppSettings appSettings = AppSettings();

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            appSettings.primaryBackgroundColor,
            appSettings.secondaryBackgroundColor,
          ],
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          flexibleSpace: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  appSettings.gradientStartColor,
                  appSettings.gradientEndColor,
                ],
              ),
            ),
          ),
          title: Text('Conversation History', style: TextStyle(fontSize: isTablet ? 24 : 20, color: Colors.white, fontWeight: FontWeight.bold)),
          iconTheme: const IconThemeData(color: Colors.white),
          actions: [
            if (widget.isPremium) ...[
              IconButton(icon: Icon(Icons.picture_as_pdf, size: isTablet ? 28 : 24, color: Colors.white), onPressed: () => _exportPDF(context), tooltip: 'Export PDF'),
              IconButton(icon: Icon(Icons.clear_all, size: isTablet ? 28 : 24, color: Colors.white), onPressed: () => _clearAll(context), tooltip: 'Clear All'),
            ],
          ],
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator(color: Colors.white))
            : _conversations.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.history, size: isTablet ? 80 : 64, color: Colors.white70),
                        SizedBox(height: isTablet ? 24 : 16),
                        Text('No conversations yet', style: TextStyle(color: Colors.white, fontSize: isTablet ? 24 : 20, fontWeight: FontWeight.bold)),
                        SizedBox(height: isTablet ? 16 : 12),
                        Text('Start recording to see your conversations here', style: TextStyle(color: Colors.white70, fontSize: isTablet ? 18 : 16), textAlign: TextAlign.center),
                      ],
                    ),
                  )
                : Padding(
                    padding: EdgeInsets.all(isTablet ? 24 : 16),
                    child: isTablet
                        ? GridView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: screenSize.width > 1200 ? 3 : 2,
                              childAspectRatio: 1.0,
                              crossAxisSpacing: 16,
                              mainAxisSpacing: 16,
                            ),
                            itemCount: _conversations.length,
                            itemBuilder: (context, index) {
                              return _buildConversationCard(context, _conversations[index], index, isTablet);
                            },
                          )
                        : ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            itemCount: _conversations.length,
                            itemBuilder: (context, index) {
                              return _buildConversationCard(context, _conversations[index], index, isTablet);
                            },
                          ),
                  ),
      ),
    );
  }

  Widget _buildConversationCard(BuildContext context, Conversation conversation, int index, bool isTablet) {
    final isUrdu = conversation.language == 'Urdu';
    final AppSettings appSettings = AppSettings();
    
    return Card(
      color: appSettings.cardColor.withValues(alpha: 0.9),
      margin: EdgeInsets.only(bottom: isTablet ? 20 : 16),
      elevation: 8,
      shadowColor: appSettings.primaryAccentColor.withValues(alpha: 0.3),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: isTablet ? 400 : 320, minHeight: isTablet ? 200 : 160),
          child: Column(
            children: [
              Container(
                padding: EdgeInsets.all(isTablet ? 20 : 16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Conversation #${_conversations.length - index}',
                            style: TextStyle(color: Colors.white, fontSize: isTablet ? 20 : 18, fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            GestureDetector(
                              onTap: () => _exportSingleConversationPDF(context, conversation, index),
                              child: Container(
                                padding: EdgeInsets.all(isTablet ? 8 : 6),
                                decoration: BoxDecoration(
                                  color: Colors.red.withValues(alpha: 0.8),
                                  borderRadius: BorderRadius.circular(8),
                                  boxShadow: [BoxShadow(color: Colors.red.withValues(alpha: 0.3), blurRadius: 4, offset: const Offset(0, 2))],
                                ),
                                child: Icon(Icons.picture_as_pdf, color: Colors.white, size: isTablet ? 20 : 16),
                              ),
                            ),
                            SizedBox(width: isTablet ? 12 : 8),
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: isTablet ? 12 : 8, vertical: isTablet ? 6 : 4),
                              decoration: BoxDecoration(color: isUrdu ? Colors.green : Colors.blue, borderRadius: BorderRadius.circular(12)),
                              child: Text(
                                conversation.language,
                                style: TextStyle(color: Colors.white, fontSize: isTablet ? 14 : 12, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    SizedBox(height: isTablet ? 12 : 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Recorded: ${_formatDateTime(conversation.timestamp)}',
                        style: TextStyle(color: Colors.grey[400], fontSize: isTablet ? 14 : 12),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(isTablet ? 20 : 16, 0, isTablet ? 20 : 16, isTablet ? 20 : 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(isTablet ? 16 : 12),
                        decoration: BoxDecoration(
                          color: isUrdu ? Colors.green.withValues(alpha: 0.1) : Colors.grey[800],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: isUrdu ? Colors.green : Colors.grey[600]!),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('Original Text:', style: TextStyle(color: isUrdu ? Colors.green : Colors.white, fontWeight: FontWeight.bold, fontSize: isTablet ? 16 : 14)),
                            SizedBox(height: isTablet ? 10 : 8),
                            ConstrainedBox(
                              constraints: BoxConstraints(maxHeight: isTablet ? 120 : 100),
                              child: SingleChildScrollView(
                                child: SelectableText(
                                  conversation.text,
                                  style: TextStyle(color: Colors.white, fontSize: isTablet ? 18 : 16, height: 1.4),
                                  textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (conversation.translatedText != null && conversation.translatedText!.isNotEmpty) ...[
                        SizedBox(height: isTablet ? 16 : 12),
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(isTablet ? 16 : 12),
                          decoration: BoxDecoration(
                            color: Colors.blue.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.blue),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('Translation:', style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold, fontSize: isTablet ? 16 : 14)),
                              SizedBox(height: isTablet ? 10 : 8),
                              ConstrainedBox(
                                constraints: BoxConstraints(maxHeight: isTablet ? 120 : 100),
                                child: SingleChildScrollView(
                                  child: SelectableText(
                                    conversation.translatedText!,
                                    style: TextStyle(color: Colors.white, fontSize: isTablet ? 18 : 16, height: 1.4),
                                    textDirection: !isUrdu ? TextDirection.rtl : TextDirection.ltr,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

