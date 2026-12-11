'use strict';
/* eslint no-process-env: 0 */

const env = process.env.NODE_ENV || 'production';

module.exports = {
  bankHolidaysApi: 'https://www.gov.uk/bank-holidays.json',
  bankHolidaysApiTimeoutMs: parseInt(process.env.BANK_HOLIDAYS_API_TIMEOUT_MS, 10) || 5000,
  inputDateFormat: 'YYYY-MM-DD',
  displayDateFormat: 'D MMMM YYYY',
  env: env,
  bannerFeedbackUrl: 'https://ukhomeoffice.qualtrics.com/jfe/form/SV_0fBOC4ZpUAV2gIu?Source=BetaBanner',
  hosts: {
    acceptanceTests: process.env.ACCEPTANCE_HOST_NAME || `http://localhost:${process.env.PORT || 8080}`
  },
  redis: {
    port: process.env.REDIS_PORT || '6379',
    host: process.env.REDIS_HOST || '127.0.0.1'
  },
  deIndexForm: process.env.DEINDEX_FORM
};
