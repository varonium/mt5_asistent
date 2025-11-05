#property strict
#property version   "1.0"
#property description "EA Asisten MT5: Analisis pasar, TP/SL, Telegram, OpenAPI"

#include "include/Utils.mqh"
#include "include/Config.mqh"
#include "include/Logger.mqh"
#include "include/HttpClient.mqh"
#include "include/TelegramNotifier.mqh"
#include "include/RiskManager.mqh"
#include "include/SignalAnalyzer.mqh"

// ======================
// Input Parameters
// ======================
input string   InpSymbols                  = "";                 // Daftar simbol dipisah koma (kosong = simbol chart)
input ENUM_TIMEFRAMES InpTimeframe         = PERIOD_H1;          // Timeframe analisis
input int      InpAnalysisIntervalSec      = 300;                // Interval analisis (detik)
input double   InpThresholdSignalStrength  = 0.6;                // Threshold kekuatan sinyal (0..1)
input int      InpLookbackBars             = 200;                // Jumlah bar untuk analisis

// Filter indikator
input int      InpFastMAPeriod             = 20;                 // Periode MA cepat
input int      InpSlowMAPeriod             = 50;                 // Periode MA lambat
input bool     InpUseRSIFilter             = true;               // Gunakan filter RSI
input int      InpRSIPeriod                = 14;                 // Periode RSI
input double   InpRSIOverbought            = 70.0;               // RSI overbought
input double   InpRSIOversold              = 30.0;               // RSI oversold

// Risk/Reward & TP/SL
input bool     InpUseATRForSL              = true;               // Gunakan ATR untuk SL
input int      InpATRPeriod                = 14;                 // Periode ATR
input double   InpATRMultiplier            = 1.5;                // Kelipatan ATR untuk SL
input double   InpDefaultSLPoints          = 500;                // SL default (points) bila tidak pakai ATR
input double   InpTP_R1                    = 1.0;                // TP level 1 = R multiple
input double   InpTP_R2                    = 2.0;                // TP level 2 = R multiple
input double   InpTP_R3                    = 3.0;                // TP level 3 = R multiple

// Telegram
input bool     InpSendTelegram             = false;              // Kirim sinyal via Telegram
input string   InpTelegramBotToken         = "";                 // Token Bot Telegram
input string   InpTelegramChatId           = "";                 // Chat ID (group/channel)

// OpenAPI eksternal (opsional)
input bool     InpUseOpenAPI               = false;              // Gunakan OpenAPI untuk analisis
input string   InpOpenAPIUrl               = "";                 // URL endpoint OpenAPI
input string   InpOpenAPIKey               = "";                 // API key/token untuk OpenAPI

// Lainnya
input int      InpSignalExpiryMinutes      = 60;                 // Masa berlaku sinyal (menit)
input bool     InpAutoTrade                = false;              // Opsi auto trade (default off)

// ======================
// Global State
// ======================
Logger         g_logger;
Config         g_config;
string         g_symbols[];

// ======================
// Helpers
// ======================
bool BuildConfigFromInputs(Config &cfg)
{
   cfg.timeframe                 = InpTimeframe;
   cfg.analysis_interval_sec     = InpAnalysisIntervalSec;
   cfg.threshold_signal_strength = InpThresholdSignalStrength;
   cfg.lookback_bars             = InpLookbackBars;

   cfg.fast_ma_period            = InpFastMAPeriod;
   cfg.slow_ma_period            = InpSlowMAPeriod;
   cfg.use_rsi_filter            = InpUseRSIFilter;
   cfg.rsi_period                = InpRSIPeriod;
   cfg.rsi_overbought            = InpRSIOverbought;
   cfg.rsi_oversold              = InpRSIOversold;

   cfg.use_atr_for_sl            = InpUseATRForSL;
   cfg.atr_period                = InpATRPeriod;
   cfg.atr_multiplier            = InpATRMultiplier;
   cfg.fixed_sl_points           = InpDefaultSLPoints;
   cfg.tp_r1                     = InpTP_R1;
   cfg.tp_r2                     = InpTP_R2;
   cfg.tp_r3                     = InpTP_R3;

   cfg.send_telegram             = InpSendTelegram;
   cfg.telegram_bot_token        = InpTelegramBotToken;
   cfg.telegram_chat_id          = InpTelegramChatId;

   cfg.use_openapi               = InpUseOpenAPI;
   cfg.openapi_url               = InpOpenAPIUrl;
   cfg.openapi_key               = InpOpenAPIKey;

   cfg.signal_expiry_minutes     = InpSignalExpiryMinutes;
   cfg.auto_trade                = InpAutoTrade;

   return true;
}

void InitSymbols()
{
   string tmp = InpSymbols;
   StringTrimLeft(tmp);
   StringTrimRight(tmp);
   if(tmp == "")
   {
      ArrayResize(g_symbols,1);
      g_symbols[0] = Symbol();
      return;
   }
   Utils_Split(tmp, ',', g_symbols);
   for(int i=0;i<ArraySize(g_symbols);i++)
   {
      string t = g_symbols[i];
      StringTrimLeft(t);
      StringTrimRight(t);
      g_symbols[i] = t;
   }
}

bool QueryOpenAPI(const string symbol, const ENUM_TIMEFRAMES tf, TradeSignal &signal)
{
   if(!g_config.use_openapi || g_config.openapi_url=="") return false;
   // Bangun payload JSON sederhana dengan ringkasan data OHLC
   MqlRates rates[];
   int copied = CopyRates(symbol, tf, 0, MathMax(50, g_config.lookback_bars), rates);
   if(copied<=0)
   {
      g_logger.Error(StringFormat("Gagal CopyRates untuk %s", symbol));
      return false;
   }
   string json = "{";
   json += StringFormat("\"symbol\":\"%s\",", symbol);
   json += StringFormat("\"timeframe\":\"%s\",", Utils_TimeframeToString(tf));
   json += "\"bars\":[";
   for(int i=copied-1;i>=0;i--)
   {
      json += StringFormat("{\"time\":%d,\"o\":%.*f,\"h\":%.*f,\"l\":%.*f,\"c\":%.*f}",
                           (int)rates[i].time,
                           Utils_Digits(symbol), rates[i].open,
                           Utils_Digits(symbol), rates[i].high,
                           Utils_Digits(symbol), rates[i].low,
                           Utils_Digits(symbol), rates[i].close);
      if(i>0) json += ",";
   }
   json += "]}";

   string headers[2];
   headers[0] = "Content-Type: application/json";
   headers[1] = (g_config.openapi_key!="") ? ("Authorization: Bearer "+g_config.openapi_key) : "";
   int headers_count = (headers[1]=="") ? 1 : 2;

   string response;
   int status = HttpClient_PostJSON(g_config.openapi_url, headers, headers_count, json, response);
   if(status!=200)
   {
      g_logger.Error(StringFormat("OpenAPI status %d: %s", status, response));
      return false;
   }
   // Parse minimal JSON: direction, entry, sl, tp1, tp2, tp3, strength
   string dir = Utils_JsonGetString(response, "direction");
   if(dir=="") return false;
   signal.symbol    = symbol;
   signal.timeframe = tf;
   signal.direction = (dir=="buy")? SIGNAL_BUY : (dir=="sell"? SIGNAL_SELL : SIGNAL_NONE);
   signal.entry     = Utils_JsonGetDouble(response, "entry");
   signal.sl        = Utils_JsonGetDouble(response, "sl");
   signal.tp1       = Utils_JsonGetDouble(response, "tp1");
   signal.tp2       = Utils_JsonGetDouble(response, "tp2");
   signal.tp3       = Utils_JsonGetDouble(response, "tp3");
   signal.strength  = Utils_JsonGetDouble(response, "strength");
   signal.rr1       = Utils_ComputeRR(signal.entry, signal.sl, signal.tp1, signal.direction);
   signal.rr2       = Utils_ComputeRR(signal.entry, signal.sl, signal.tp2, signal.direction);
   signal.rr3       = Utils_ComputeRR(signal.entry, signal.sl, signal.tp3, signal.direction);
   signal.expiry    = (datetime)(TimeCurrent() + g_config.signal_expiry_minutes*60);
   return true;
}

void AnalyzeAndNotify(const string symbol)
{
   TradeSignal sig;

   bool gotRemote = QueryOpenAPI(symbol, g_config.timeframe, sig);
   if(!gotRemote)
   {
      bool ok = SignalAnalyzer_AnalyzeSymbol(symbol, g_config, sig);
      if(!ok || sig.direction==SIGNAL_NONE || sig.strength < g_config.threshold_signal_strength)
      {
         g_logger.Info(StringFormat("Tidak ada sinyal kuat untuk %s", symbol));
         return;
      }
   }

   // Kirim Telegram jika diaktifkan
   if(g_config.send_telegram)
   {
      bool sent = TelegramNotifier_SendSignal(sig, g_config, g_logger);
      if(!sent)
         g_logger.Error("Gagal mengirim sinyal ke Telegram.");
   }

   // Opsi auto trade (tidak diaktifkan secara default)
   if(g_config.auto_trade)
      RiskManager_PlaceSignalTrade(sig, g_config, g_logger);
}

// ======================
// EA Event Handlers
// ======================
int OnInit()
{
   BuildConfigFromInputs(g_config);
   g_logger.Init("mt5_asisten_log.csv");
   InitSymbols();

   EventSetTimer(g_config.analysis_interval_sec);
   g_logger.Info(StringFormat("EA dimulai. Simbol: %s. TF: %s. Interval: %d detik", 
                              ArraySize(g_symbols)>0?Utils_Join(g_symbols, ','):"(kosong)",
                              Utils_TimeframeToString(g_config.timeframe),
                              g_config.analysis_interval_sec));
   return(INIT_SUCCEEDED);
}

void OnDeinit(const int reason)
{
   EventKillTimer();
   g_logger.Info(StringFormat("EA berhenti. Alasan: %d", reason));
   g_logger.Close();
}

void OnTimer()
{
   for(int i=0;i<ArraySize(g_symbols);i++)
   {
      AnalyzeAndNotify(g_symbols[i]);
   }
}

void OnTick()
{
   // Biarkan OnTimer mengatur ritme analisis agar efisien.
}