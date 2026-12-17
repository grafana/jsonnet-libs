{
  // Apply labels to both rates and add errLabels only to the numerator.
  // Pass PromQL matchers without braces.
  errors(metric, errLabels, labels)::
    local failures = if labels == '' then errLabels else labels + ', ' + errLabels;
    |||
      (
        sum(rate(%(metric)s{%(failures)s}[$__rate_interval]))
        or vector(0)
      )
      /
      sum(rate(%(metric)s{%(labels)s}[$__rate_interval]))
    ||| % { metric: metric, failures: failures, labels: labels },

  // Keep named statuses such as "error" alongside HTTP status classes.
  requestsByStatus(requests):: |||
    sum by (status) (
      label_replace(label_replace(%s,
        "status", "${1}xx", "status_code", "([0-9]).."),
        "status", "${1}", "status_code", "([a-zA-Z]+)")
    )
  ||| % requests,

  // Aggregate native histogram rates before computing the request-weighted mean.
  latency(histogramRate, fallback=null)::
    local combined = 'sum(%s)' % histogramRate;
    // Both results are unlabelled. PromQL or keeps the native sample when present.
    local preferNative(native, classic) =
      if fallback == null then native else '(%s) or (%s)' % [native, classic];
    {
      percentile(p):: preferNative(
        'histogram_quantile(%s, %s)' % [p, combined],
        fallback.percentile(p),
      ),
      average: preferNative('histogram_avg(%s)' % combined, fallback.average),
    },

  // Use raw or recorded classic histogram rates. Durations stay in seconds.
  classicLatency(bucket, sum, count):: {
    percentile(p):: 'histogram_quantile(%s, sum by (le) (%s))' % [p, bucket],
    average: 'sum(%s) / sum(%s)' % [sum, count],
  },

  outcomes(total, failed):: {
    successful: '%s - %s' % [total, failed],
    failed: failed,
  },
}
