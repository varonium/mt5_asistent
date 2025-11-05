#ifndef __CONFIG_MQH__
#define __CONFIG_MQH__

struct Config
{
   // Core
   ENUM_TIMEFRAMES timeframe;
   int      analysis_interval_sec;
   double   threshold_signal_strength;
   int      lookback_bars;

   // Indicators
   int      fast_ma_period;
   int      slow_ma_period;
   bool     use_rsi_filter;
   int      rsi_period;
   double   rsi_overbought;
   double   rsi_oversold;

   // Risk/Reward
   bool     use_atr_for_sl;
   int      atr_period;
   double   atr_multiplier;
   double   fixed_sl_points;
   double   tp_r1;
   double   tp_r2;
   double   tp_r3;

   // Telegram
   bool     send_telegram;
   string   telegram_bot_token;
   string   telegram_chat_id;

   // OpenAPI
   bool     use_openapi;
   string   openapi_url;
   string   openapi_key;

   // Others
   int      signal_expiry_minutes;
   bool     auto_trade;
};

#endif // __CONFIG_MQH__
