/*
 * Copyright (C) EdgeTX
 *
 * Based on code named
 *   opentx - https://github.com/opentx/opentx
 *   th9x - http://code.google.com/p/th9x
 *   er9x - http://code.google.com/p/er9x
 *   gruvin9x - http://code.google.com/p/gruvin9x
 *
 * License GPLv2: http://www.gnu.org/licenses/gpl-2.0.html
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License version 2 as
 * published by the Free Software Foundation.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 */

#include "edgetx.h"

enum TurkishPrompts {
  TR_PROMPT_NUMBERS_BASE = 0,
  TR_PROMPT_ZERO = TR_PROMPT_NUMBERS_BASE + 0,        // 0-99
  TR_PROMPT_HUNDRED = TR_PROMPT_NUMBERS_BASE + 100,   // yuz, iki yuz .. dokuz yuz
  TR_PROMPT_THOUSAND = TR_PROMPT_NUMBERS_BASE + 109,  // bin
  TR_PROMPT_MINUS = TR_PROMPT_NUMBERS_BASE + 111,     // eksi
  TR_PROMPT_POINT_BASE = 167,                         // virgul sifir .. virgul dokuz
};

// Turkce'de birimler cogul eki almaz

I18N_PLAY_FUNCTION(tr, pushUnit, uint8_t unit)
{
  PUSH_UNIT_PROMPT(unit, 1);
}

I18N_PLAY_FUNCTION(tr, playNumber, getvalue_t number, uint8_t unit, uint8_t att)
{
  // "yuzde seksen": yuzde sayidan once soylenir
  if (unit == UNIT_PERCENT) {
    tr_pushUnit(unit, id, fragmentVolume);
    unit = 0;
  }

  if (number < 0) {
    PUSH_NUMBER_PROMPT(TR_PROMPT_MINUS);
    number = -number;
  }

  int8_t mode = MODE(att);
  if (mode > 0) {
    if (mode == 2) {
      number /= 10;
    }
    div_t qr = div((int)number, 10);
    if (qr.rem) {
      PLAY_NUMBER(qr.quot, 0, 0);
      PUSH_NUMBER_PROMPT(TR_PROMPT_POINT_BASE + qr.rem);
      number = -1;
    }
    else {
      number = qr.quot;
    }
  }

  if (number >= 1000) {
    // "bir bin" degil "bin"
    if (number >= 2000) {
      PLAY_NUMBER(number / 1000, 0, 0);
    }
    PUSH_NUMBER_PROMPT(TR_PROMPT_THOUSAND);
    number %= 1000;
    if (number == 0)
      number = -1;
  }
  if (number >= 100) {
    PUSH_NUMBER_PROMPT(TR_PROMPT_HUNDRED + (number / 100) - 1);
    number %= 100;
    if (number == 0)
      number = -1;
  }
  if (number >= 0) {
    PUSH_NUMBER_PROMPT(TR_PROMPT_ZERO + number);
  }

  if (unit) {
    tr_pushUnit(unit, id, fragmentVolume);
  }
}

I18N_PLAY_FUNCTION(tr, playDuration, int seconds PLAY_DURATION_ATT)
{
  if (seconds == 0) {
    PLAY_NUMBER(seconds, 0, 0);
    return;
  }

  if (seconds < 0) {
    PUSH_NUMBER_PROMPT(TR_PROMPT_MINUS);
    seconds = -seconds;
  }

  if (IS_PLAY_LONG_TIMER()) {
    seconds += 30;
  }

  int hours = seconds / 3600;
  seconds = seconds % 3600;
  int minutes = seconds / 60;
  seconds = seconds % 60;

  if (hours > 0 || IS_PLAY_TIME()) {
    PLAY_NUMBER(hours, UNIT_HOURS, 0);
  }
  if (minutes > 0) {
    PLAY_NUMBER(minutes, UNIT_MINUTES, 0);
  }
  if (!IS_PLAY_LONG_TIMER() && seconds > 0) {
    PLAY_NUMBER(seconds, UNIT_SECONDS, 0);
  }
}

LANGUAGE_PACK_DECLARE(tr, "Türkçe");
