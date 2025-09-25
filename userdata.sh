#!/bin/bash
yum update -y
yum install -y httpd php php-mysqlnd git

# Install and configure CloudWatch agent
yum install -y amazon-cloudwatch-agent
cat > /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json << 'EOF'
{
  "metrics": {
    "metrics_collected": {
      "cpu": {
        "measurement": ["cpu_usage_idle", "cpu_usage_user", "cpu_usage_system"],
        "metrics_collection_interval": 60,
        "totalcpu": false
      },
      "mem": {
        "measurement": ["mem_used", "mem_cached", "mem_total"],
        "metrics_collection_interval": 60
      }
    }
  }
}
EOF
/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl -a fetch-config -m ec2 -s -c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json

# Create simple PHP application
cat > /var/www/html/index.php << 'EOF'
<?php
// Simple PHP application
echo "<h1>Welcome to AWS Web Application</h1>";
echo "<p>Server: " . gethostname() . "</p>";
echo "<p>Current time: " . date('Y-m-d H:i:s') . "</p>";

// Database connection details will be set via environment variables
$db_host = getenv('DB_HOST');
$db_name = getenv('DB_NAME');
$db_user = getenv('DB_USER');
$db_pass = getenv('DB_PASS');

if ($db_host && $db_user && $db_pass) {
    try {
        $db = new PDO("mysql:host=$db_host;dbname=$db_name", $db_user, $db_pass);
        echo "<p>Database connection: <span style='color: green;'>Successful</span></p>";
    } catch (PDOException $e) {
        echo "<p>Database connection: <span style='color: red;'>Failed - " . $e->getMessage() . "</span></p>";
    }
} else {
    echo "<p>Database connection: <span style='color: orange;'>Configuration missing</span></p>";
}
?>
EOF

systemctl start httpd
systemctl enable httpd