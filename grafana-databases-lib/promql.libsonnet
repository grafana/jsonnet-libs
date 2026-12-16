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
}
