# AWS Lambda -- EBS Snapshot Cleanup

A Python AWS Lambda function that inspects EC2 instances, EBS volumes,
and EBS snapshots in the AWS Region where the Lambda function runs. It
prints diagnostic information to Amazon CloudWatch Logs and deletes
snapshots whose associated EBS volume can no longer be found.

> **Warning:** This function performs destructive actions. Test it in a
> non-production AWS account or with disposable resources first. Review
> the snapshots it may delete before running it against important data.

## What the function does

When invoked, the Lambda function:

1.  Lists EC2 instances in the `running` state and prints their instance
    IDs.
2.  Lists EBS volumes in the current Region and prints each volume's ID,
    state, and attachment information.
3.  Lists EBS snapshots owned by the AWS account and prints the total
    count.
4.  Checks the volume associated with each snapshot.
5.  If AWS returns `InvalidVolume.NotFound` for that volume, deletes the
    associated snapshot.
6.  Prints progress and results to CloudWatch Logs.

The function also prints a message if a snapshot has no `VolumeId` in
the response and attempts to delete that snapshot.

## Project structure

``` text
ebs-snapshot-cleanup/
├── lambda_function.py
└── README.md
```

`lambda_function.py` contains the Lambda handler and cleanup logic.

## Requirements

-   An AWS account.
-   An AWS Lambda function using Python.
-   An execution role for the Lambda function.
-   Permission to call the required EC2 APIs.
-   CloudWatch Logs permissions so Lambda can write execution logs.

The code uses `boto3`, which is included in the standard AWS Lambda
Python runtime.

## Required IAM permissions

Attach an IAM policy to the Lambda execution role that allows these
actions:

  -----------------------------------------------------------------------
  IAM action                          Why it is needed
  ----------------------------------- -----------------------------------
  `ec2:DescribeInstances`             List running EC2 instances

  `ec2:DescribeVolumes`               List volumes and check a snapshot's
                                      source volume

  `ec2:DescribeSnapshots`             List snapshots owned by the account

  `ec2:DeleteSnapshot`                Delete a snapshot when the code's
                                      deletion condition is met

  `logs:CreateLogGroup`               Allow creation of the log group

  `logs:CreateLogStream`              Allow creation of log streams

  `logs:PutLogEvents`                 Write log output to CloudWatch
  -----------------------------------------------------------------------

For practice, you can attach the AWS-managed
`AWSLambdaBasicExecutionRole` for the CloudWatch Logs permissions, and
create a separate EC2 permissions policy for the EC2 actions above.
Follow least-privilege practices for real environments.

## Configure and deploy

1.  Open **AWS Lambda** in the AWS Region where your test EC2 resources
    and snapshots exist.
2.  Create or open your Lambda function.
3.  Select a Python runtime.
4.  Open the **Code** tab and put the function code in
    `lambda_function.py`.
5.  Confirm that the Lambda execution role has the required permissions.
6.  Select **Deploy** to publish the code.

The code creates its EC2 client without specifying a Region, so `boto3`
uses the Lambda function's Region. EC2 instances, volumes, and snapshots
in other Regions will not be inspected by this code.

## Run a manual test

The handler does not read any fields from the event object. For a manual
test event, use an empty JSON object:

``` json
{}
```

Then:

1.  Open the **Test** tab.
2.  Create or edit a test event with `{}` as its JSON.
3.  Save the event.
4.  Select **Deploy** if you have made code changes.
5.  Select **Test** to invoke the function.

## View execution output

The function uses `print(..., flush=True)` to write progress messages.

To view them:

1.  Open the Lambda function.
2.  Select **Monitor**.
3.  Select **View CloudWatch logs**.
4.  Open the latest log stream for the invocation.

You should see sections similar to:

``` text
========== LAMBDA EXECUTION STARTED ==========

========== RUNNING EC2 INSTANCES ==========
Instance ID: i-...
Total Running Instances: ...

========== EBS VOLUMES ==========
Volume ID: vol-...
Volume State: ...
Attachments: ...
Total Volumes: ...

========== EBS SNAPSHOTS ==========
Total Snapshots: ...

Checking Snapshot: snap-...
Associated Volume ID: vol-...
```

If a source volume is missing, the function should log the
`InvalidVolume.NotFound` error and then log the snapshot deletion
attempt.

## Important behavior and limitations

-   `describe_snapshots(OwnerIds=['self'])` lists snapshots owned by the
    account in the Lambda function's current Region.
-   `describe_volumes()` lists volumes in that same Region.
-   `active_instance_ids` is collected and printed, but it is **not
    currently used** to decide whether a snapshot should be deleted.
-   If the associated volume exists but is detached, this version does
    **not** delete its snapshot.
-   A snapshot without a `VolumeId` is sent to `DeleteSnapshot` by this
    code. AWS may reject the request if the snapshot cannot be deleted.
-   The code handles `InvalidVolume.NotFound`. Other AWS API errors are
    raised and can cause the invocation to fail.
-   A successful Lambda invocation does not necessarily mean a snapshot
    was deleted. Check the CloudWatch output to see which conditions
    were met.

## Safety checklist

Before each test:

-   Confirm the Lambda function is in the intended AWS Region.
-   Confirm the snapshots belong to the test account.
-   Review the snapshot IDs shown in the logs.
-   Make sure the execution role has only the permissions required for
    the exercise.
-   Do not run this cleanup against production snapshots without adding
    safeguards, review, and testing.

## Learning goals

This project is useful for practicing:

-   AWS Lambda manual invocation and test events.
-   Using `boto3` to call EC2 APIs.
-   Listing EC2 instances, EBS volumes, and EBS snapshots.
-   Python loops, sets, `try` / `except`, and AWS `ClientError`
    handling.
-   Reading Lambda execution output in CloudWatch Logs.
-   IAM permissions for Lambda execution roles.
