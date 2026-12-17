//+------------------------------------------------------------------+
//|               Account illustrate.mq5                             |
//|   Copyright 2026, MetaQuotes Ltd.Amin Syahi   www.siamin.ir      |
//+------------------------------------------------------------------+
#property copyright "Amin Syahi"
#property version   "1.00"
#property description "Profit Panel - Standalone Account Info Display (All Symbols)"
#property indicator_chart_window
#property indicator_buffers 0
#property indicator_plots   0

//--- setting panel
input group "--- setting ---"
input bool     Show_Profit_Panel   = true;
input int      Panel_Right_Margin  = 12;
input int      Panel_Bottom_Margin = 15;
input int      Panel_Font_Size     = 9;
input int      History_Days        = 365;
input color    Color_Price         = clrWhite;
input color    Color_Profit        = clrLime;
input color    Color_Loss          = clrRed;
input color    Color_Balance       = clrLime;

//+------------------------------------------------------------------+
int OnInit()
  {
   Print("Profit Panel initialized. Font=", Panel_Font_Size);
   EventSetTimer(1);
   UpdateProfitPanel();
   return(INIT_SUCCEEDED);
  }

//+------------------------------------------------------------------+
void OnDeinit(const int reason)
  {
   EventKillTimer();
   ObjectsDeleteAll(0, "AMA_PANEL_");
  }

//+------------------------------------------------------------------+
void DrawPanelText(string name, string text, color clr, int font_size, int y_offset)
  {
   if(ObjectFind(0, name) >= 0) ObjectDelete(0, name);
   ObjectCreate(0, name, OBJ_LABEL, 0, 0, 0);
   ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_RIGHT_LOWER);
   ObjectSetInteger(0, name, OBJPROP_ANCHOR, ANCHOR_RIGHT_LOWER);
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, Panel_Right_Margin);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y_offset);
   ObjectSetString(0, name, OBJPROP_TEXT, text);
   ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE, font_size);
   ObjectSetString(0, name, OBJPROP_FONT, "Arial Bold");
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
  }

//+------------------------------------------------------------------+
void UpdateProfitPanel()
  {
   if(!Show_Profit_Panel) return;

   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   string price_str = DoubleToString(bid, _Digits);

   double today_profit = 0.0, month_profit = 0.0, total_profit = 0.0;
   double last_week_profit = 0.0, last_day_profit = 0.0;
   double this_week_profit = 0.0, last_month_profit = 0.0;
   double commission_swap = 0.0;

   MqlDateTime now;
   TimeToStruct(TimeCurrent(), now);
   datetime today_start = StringToTime(StringFormat("%04d.%02d.%02d 00:00", now.year, now.mon, now.day));
   datetime month_start = StringToTime(StringFormat("%04d.%02d.01 00:00", now.year, now.mon));

   //--- last month range
   int last_month_year  = now.year;
   int last_month_month = now.mon - 1;
   if(last_month_month < 1)
     {
      last_month_month = 12;
      last_month_year--;
     }
   datetime last_month_start = StringToTime(StringFormat("%04d.%02d.01 00:00", last_month_year, last_month_month));
   datetime last_month_end   = month_start;

   //--- last day range
   datetime last_day_start = today_start - 86400;
   datetime last_day_end   = today_start;

   //--- week ranges
   int dow = now.day_of_week;
   int days_since_monday = (dow == 0) ? 6 : (dow - 1);
   datetime this_week_start = today_start - (datetime)days_since_monday * 86400;
   datetime last_week_start = this_week_start - 7 * 86400;
   datetime last_week_end   = this_week_start;

   datetime total_start = TimeCurrent() - (datetime)History_Days * 86400;

   if(HistorySelect(total_start, TimeCurrent() + 60))
     {
      int total = HistoryDealsTotal();
      for(int i = 0; i < total; i++)
        {
         ulong ticket = HistoryDealGetTicket(i);
         if(ticket == 0) continue;

         long entry = HistoryDealGetInteger(ticket, DEAL_ENTRY);
         if(entry != DEAL_ENTRY_OUT && entry != DEAL_ENTRY_OUT_BY) continue;

         double deal_comm_swap = HistoryDealGetDouble(ticket, DEAL_COMMISSION)
                               + HistoryDealGetDouble(ticket, DEAL_SWAP);
         commission_swap += deal_comm_swap;

         double profit = HistoryDealGetDouble(ticket, DEAL_PROFIT) + deal_comm_swap;
         datetime deal_time = (datetime)HistoryDealGetInteger(ticket, DEAL_TIME);

         total_profit += profit;
         if(deal_time >= month_start) month_profit += profit;
         if(deal_time >= last_month_start && deal_time < last_month_end) last_month_profit += profit;
         if(deal_time >= today_start) today_profit += profit;
         if(deal_time >= last_day_start && deal_time < last_day_end) last_day_profit += profit;
         if(deal_time >= this_week_start) this_week_profit += profit;
         if(deal_time >= last_week_start && deal_time < last_week_end) last_week_profit += profit;
        }
     }

   double floating = AccountInfoDouble(ACCOUNT_EQUITY) - AccountInfoDouble(ACCOUNT_BALANCE);
   double balance = AccountInfoDouble(ACCOUNT_BALANCE);

   string p_price     = price_str;
   string acc_balance = StringFormat("BALANCE: %s%.2f", (balance >= 0 ? "$" : "-$"), MathAbs(balance));
   string p_total     = StringFormat("TOTAL: %s%.2f", (total_profit >= 0 ? "$" : "-$"), MathAbs(total_profit));
   string p_today     = StringFormat("TODAY: %s%.2f", (today_profit >= 0 ? "$" : "-$"), MathAbs(today_profit));
   string p_lday      = StringFormat("LAST DAY: %s%.2f", (last_day_profit >= 0 ? "$" : "-$"), MathAbs(last_day_profit));
   string p_week      = StringFormat("WEEK: %s%.2f", (this_week_profit >= 0 ? "$" : "-$"), MathAbs(this_week_profit));
   string p_lweek     = StringFormat("LAST WEEK: %s%.2f", (last_week_profit >= 0 ? "$" : "-$"), MathAbs(last_week_profit));
   string p_month     = StringFormat("MONTH: %s%.2f", (month_profit >= 0 ? "$" : "-$"), MathAbs(month_profit));
   string p_lmonth    = StringFormat("LAST MONTH: %s%.2f", (last_month_profit >= 0 ? "$" : "-$"), MathAbs(last_month_profit));
   string p_float     = StringFormat("FLOATING: %s%.2f", (floating >= 0 ? "$" : "-$"), MathAbs(floating));
   string commission_swap_str = StringFormat("COMM & SWAP: %s%.2f", (commission_swap >= 0 ? "$" : "-$"), MathAbs(commission_swap));

   int y_base = Panel_Bottom_Margin;
   int line_h = Panel_Font_Size + 25;

   DrawPanelText("AMA_PANEL_FLOAT",  p_float,            (floating >= 0 ? Color_Profit : Color_Loss),          Panel_Font_Size,     y_base + line_h*1);
   DrawPanelText("AMA_PANEL_TODAY",  p_today,            (today_profit >= 0 ? Color_Profit : Color_Loss),      Panel_Font_Size,     y_base + line_h*2);
   DrawPanelText("AMA_PANEL_LDAY",   p_lday,             (last_day_profit >= 0 ? Color_Profit : Color_Loss),   Panel_Font_Size,     y_base + line_h*3);
   DrawPanelText("AMA_PANEL_WEEK",   p_week,             (this_week_profit >= 0 ? Color_Profit : Color_Loss),  Panel_Font_Size,     y_base + line_h*4);
   DrawPanelText("AMA_PANEL_LWEEK",  p_lweek,            (last_week_profit >= 0 ? Color_Profit : Color_Loss),  Panel_Font_Size,     y_base + line_h*5);
   DrawPanelText("AMA_PANEL_MONTH",  p_month,            (month_profit >= 0 ? Color_Profit : Color_Loss),      Panel_Font_Size,     y_base + line_h*6);
   DrawPanelText("AMA_PANEL_LMONTH", p_lmonth,           (last_month_profit >= 0 ? Color_Profit : Color_Loss), Panel_Font_Size,     y_base + line_h*7);
   DrawPanelText("AMA_PANEL_SWAP",   commission_swap_str,(commission_swap <= 0 ? Color_Profit : Color_Loss),   Panel_Font_Size + 1, y_base + line_h*8);
   DrawPanelText("AMA_PANEL_TOTAL",  p_total,            (total_profit >= 0 ? Color_Profit : Color_Loss),      Panel_Font_Size + 1, y_base + line_h*9);
   DrawPanelText("AMA_PANEL_BALANCE",acc_balance,        (balance >= 0 ? Color_Balance : Color_Loss),          Panel_Font_Size + 1, y_base + line_h*10);
   DrawPanelText("AMA_PANEL_PRICE",  p_price,            Color_Price,                                          Panel_Font_Size + 1, y_base + line_h*11 + 6);
  }

//+------------------------------------------------------------------+
int OnCalculate(const int rates_total,
                const int prev_calculated,
                const datetime &time[],
                const double &open[],
                const double &high[],
                const double &low[],
                const double &close[],
                const long &tick_volume[],
                const long &volume[],
                const int &spread[])
  {
   UpdateProfitPanel();
   return(rates_total);
  }

//+------------------------------------------------------------------+
void OnTimer()
  {
   UpdateProfitPanel();
   ChartRedraw();
  }
//+------------------------------------------------------------------+