#ifndef __TELEGRAM_NOTIFIER_MQH__
#define __TELEGRAM_NOTIFIER_MQH__

#include "Config.mqh"
#include "Logger.mqh"
#include "HttpClient.mqh"
#include "SignalAnalyzer.mqh"
#include "Utils.mqh"

bool TelegramNotifier_SendSignal(const TradeSignal &sig, const Config &cfg, Logger &logger)
{
   if(!cfg.send_telegram || cfg.telegram_bot_token=="" || cfg.telegram_chat_id=="")
   {
      logger.Warn("Telegram belum dikonfigurasi.");
      return false;
   }

   string baseUrl = StringFormat("https://api.telegram.org/bot%s/sendMessage", cfg.telegram_bot_token);

   string dir = (sig.direction==SIGNAL_BUY? "BELI" : "JUAL");
   string tf  = Utils_TimeframeToString(sig.timeframe);
   string exp = TimeToString(sig.expiry, TIME_DATE|TIME_MINUTES);

   string msg = "📊 Sinyal Trading\n";
   msg += StringFormat("Pair: %s\n", sig.symbol);
   msg += StringFormat("Arah: %s\n", dir);
   msg += StringFormat("Entry: %.*f\n", Utils_Digits(sig.symbol), sig.entry);
   msg += StringFormat("TP1: %.*f (RR=%.2f)\n", Utils_Digits(sig.symbol), sig.tp1, sig.rr1);
   msg += StringFormat("TP2: %.*f (RR=%.2f)\n", Utils_Digits(sig.symbol), sig.tp2, sig.rr2);
   msg += StringFormat("TP3: %.*f (RR=%.2f)\n", Utils_Digits(sig.symbol), sig.tp3, sig.rr3);
   msg += StringFormat("SL: %.*f\n", Utils_Digits(sig.symbol), sig.sl);
   msg += StringFormat("TF: %s | Exp: %s\n", tf, exp);
   msg += StringFormat("Kekuatan: %.2f\n", sig.strength);

   string jtext = Utils_EscapeJson(msg);
   string payload = StringFormat("{\"chat_id\":\"%s\",\"text\":\"%s\",\"disable_web_page_preview\":true,\"parse_mode\":\"Markdown\"}",
                                 cfg.telegram_chat_id,
                                 jtext);

   string headers[1];
   headers[0] = "Content-Type: application/json";

   string response;
   int status = HttpClient_PostJSON(baseUrl, headers, 1, payload, response);
   if(status!=200)
   {
      logger.Error(StringFormat("Telegram status %d: %s", status, response));
      return false;
   }
   logger.Info("Sinyal dikirim ke Telegram.");
   return true;
}

#endif // __TELEGRAM_NOTIFIER_MQH__