#ifndef __SIGNAL_ANALYZER_MQH__
#define __SIGNAL_ANALYZER_MQH__

#include "Config.mqh"
#include "Utils.mqh"
#include "RiskManager.mqh"

enum SignalDirection
{
   SIGNAL_BUY = 0,
   SIGNAL_SELL = 1,
   SIGNAL_NONE = 2
};

struct TradeSignal
{
   string           symbol;
   ENUM_TIMEFRAMES  timeframe;
   SignalDirection  direction;
   double           entry;
   double           sl;
   double           tp1;
   double           tp2;
   double           tp3;
   double           rr1;
   double           rr2;
   double           rr3;
   double           strength; // 0..1
   datetime         expiry;
};

bool SignalAnalyzer_AnalyzeSymbol(const string symbol, const Config &cfg, TradeSignal &out)
{
   out.symbol    = symbol;
   out.timeframe = cfg.timeframe;
   out.direction = SIGNAL_NONE;
   out.entry     = 0.0;
   out.sl        = 0.0;
   out.tp1       = 0.0;
   out.tp2       = 0.0;
   out.tp3       = 0.0;
   out.strength  = 0.0;
   out.expiry    = (datetime)(TimeCurrent() + cfg.signal_expiry_minutes*60);

   // MA handles
   int hFast = iMA(symbol, cfg.timeframe, cfg.fast_ma_period, 0, MODE_EMA, PRICE_CLOSE);
   int hSlow = iMA(symbol, cfg.timeframe, cfg.slow_ma_period, 0, MODE_EMA, PRICE_CLOSE);
   if(hFast==INVALID_HANDLE || hSlow==INVALID_HANDLE)
      return false;

   double fastBuf[3], slowBuf[3];
   if(CopyBuffer(hFast,0,0,3,fastBuf)<2 || CopyBuffer(hSlow,0,0,3,slowBuf)<2)
      return false;

   bool trendUp   = fastBuf[0] > slowBuf[0];
   bool trendDown = fastBuf[0] < slowBuf[0];
   bool crossUp   = fastBuf[1] <= slowBuf[1] && fastBuf[0] > slowBuf[0];
   bool crossDown = fastBuf[1] >= slowBuf[1] && fastBuf[0] < slowBuf[0];

   // RSI filter
   double rsiVal = 50.0;
   if(cfg.use_rsi_filter)
   {
      int hRSI = iRSI(symbol, cfg.timeframe, cfg.rsi_period, PRICE_CLOSE);
      double rsiBuf[1];
      if(hRSI!=INVALID_HANDLE && CopyBuffer(hRSI,0,0,1,rsiBuf)==1)
         rsiVal = rsiBuf[0];
   }

   // Tentukan arah
   if((trendUp || crossUp) && (!cfg.use_rsi_filter || rsiVal < cfg.rsi_overbought))
      out.direction = SIGNAL_BUY;
   else if((trendDown || crossDown) && (!cfg.use_rsi_filter || rsiVal > cfg.rsi_oversold))
      out.direction = SIGNAL_SELL;
   else
      out.direction = SIGNAL_NONE;

   if(out.direction==SIGNAL_NONE)
      return true; // analisis selesai, hanya tidak ada sinyal

   // Entry price
   double ask = 0.0, bid = 0.0;
   SymbolInfoDouble(symbol, SYMBOL_ASK, ask);
   SymbolInfoDouble(symbol, SYMBOL_BID, bid);
   out.entry = (out.direction==SIGNAL_BUY) ? ask : bid;

   // SL distance (price)
   double slDist = RiskManager_ComputeSLDistancePrice(symbol, cfg);
   if(slDist<=0.0)
      return false;

   // SL & TP
   if(out.direction==SIGNAL_BUY)
   {
      out.sl  = out.entry - slDist;
      out.tp1 = out.entry + cfg.tp_r1 * slDist;
      out.tp2 = out.entry + cfg.tp_r2 * slDist;
      out.tp3 = out.entry + cfg.tp_r3 * slDist;
   }
   else
   {
      out.sl  = out.entry + slDist;
      out.tp1 = out.entry - cfg.tp_r1 * slDist;
      out.tp2 = out.entry - cfg.tp_r2 * slDist;
      out.tp3 = out.entry - cfg.tp_r3 * slDist;
   }

   out.rr1 = Utils_ComputeRR(out.entry, out.sl, out.tp1, out.direction);
   out.rr2 = Utils_ComputeRR(out.entry, out.sl, out.tp2, out.direction);
   out.rr3 = Utils_ComputeRR(out.entry, out.sl, out.tp3, out.direction);

   // Kekuatan sinyal: kombinasi jarak MA dan RSI alignment
   double maGap = MathAbs(fastBuf[0]-slowBuf[0]);
   double norm   = 0.0;
   // Normalize maGap relatif ke harga (sederhana)
   double price = (out.direction==SIGNAL_BUY? ask : bid);
   if(price>0.0) norm = MathMin(1.0, maGap / (price * 0.002)); // ~0.2% harga
   double rsiScore = 1.0;
   if(cfg.use_rsi_filter)
   {
      if(out.direction==SIGNAL_BUY)
         rsiScore = (rsiVal<=cfg.rsi_overbought) ? 1.0 : 0.5;
      else
         rsiScore = (rsiVal>=cfg.rsi_oversold) ? 1.0 : 0.5;
   }
   out.strength = MathMin(1.0, 0.6*norm + 0.4*rsiScore);
   return true;
}

#endif // __SIGNAL_ANALYZER_MQH__