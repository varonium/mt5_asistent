#ifndef __RISK_MANAGER_MQH__
#define __RISK_MANAGER_MQH__

#include <Trade/Trade.mqh>
#include "Config.mqh"
#include "Logger.mqh"
#include "Utils.mqh"
#include "SignalAnalyzer.mqh"

double RiskManager_ComputeSLDistancePrice(const string symbol, const Config &cfg)
{
   double pt = Utils_Point(symbol);
   if(pt<=0.0) return 0.0;
   if(cfg.use_atr_for_sl)
   {
      int hATR = iATR(symbol, cfg.timeframe, cfg.atr_period);
      double atr[1];
      if(hATR==INVALID_HANDLE || CopyBuffer(hATR,0,0,1,atr)!=1)
         return (cfg.fixed_sl_points * pt);
      return MathMax(pt, atr[0] * cfg.atr_multiplier);
   }
   return (cfg.fixed_sl_points * pt);
}

bool RiskManager_PlaceSignalTrade(const TradeSignal &sig, const Config &cfg, Logger &logger)
{
   CTrade trade;
   trade.SetTypeFilling(ORDER_FILLING_FOK);
   trade.SetTypeTime(ORDER_TIME_GTC);

   double volMin = SymbolInfoDouble(sig.symbol, SYMBOL_VOLUME_MIN);
   double volStep= SymbolInfoDouble(sig.symbol, SYMBOL_VOLUME_STEP);
   double vol    = volMin;
   if(vol<=0.0) vol = 0.01;
   if(volStep>0.0)
      vol = MathFloor(vol / volStep) * volStep;

   bool result=false;
   if(sig.direction==SIGNAL_BUY)
      result = trade.Buy(vol, sig.symbol, sig.entry, sig.sl, sig.tp1);
   else if(sig.direction==SIGNAL_SELL)
      result = trade.Sell(vol, sig.symbol, sig.entry, sig.sl, sig.tp1);
   else
      return false;

   if(!result)
   {
      logger.Error(StringFormat("AutoTrade gagal: %d", GetLastError()));
      return false;
   }
   logger.Info(StringFormat("AutoTrade sukses %s %s @ %.*f", (sig.direction==SIGNAL_BUY?"BUY":"SELL"), sig.symbol, Utils_Digits(sig.symbol), sig.entry));
   return true;
}

#endif // __RISK_MANAGER_MQH__