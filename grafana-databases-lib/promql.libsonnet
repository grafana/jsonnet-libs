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

  // Inputs are classic histogram rates in seconds, raw or recorded.
  latency(bucket, sum, count):: {
    percentile(p):: '1e3 * histogram_quantile(%s, sum by (le) (%s))' % [p, bucket],
    average: '1e3 * sum(%s) / sum(%s)' % [sum, count],
  },

  outcomes(total, failed):: {
    successful: '%s - %s' % [total, failed],
    failed: failed,
  },
}
